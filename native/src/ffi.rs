//! ABI de C para `dart:ffi`. Cada función devuelve JSON (`{"ok":…}` o
//! `{"error":"MESH_…"}`) en una cadena que Dart libera con [`nbm_liberar`].
//! Ninguna bloquea más que lo que tarda en abrir la identidad: el emparejamiento y
//! las sesiones corren en los hilos del nodo.

use crate::nodo::Nodo;
use serde_json::{Value, json};
use std::{
    ffi::{CStr, CString, c_char},
    path::Path,
    sync::Mutex,
};

static NODO: Mutex<Option<Nodo>> = Mutex::new(None);

fn texto(p: *const c_char) -> Option<String> {
    if p.is_null() {
        return None;
    }
    // SAFETY: Dart pasa cadenas UTF-8 terminadas en NUL que viven durante la llamada.
    unsafe { CStr::from_ptr(p) }
        .to_str()
        .ok()
        .map(str::to_owned)
}

fn salida(v: Value) -> *mut c_char {
    CString::new(v.to_string()).map_or(std::ptr::null_mut(), CString::into_raw)
}

fn resultado(r: crate::Result<Value>) -> *mut c_char {
    salida(match r {
        Ok(v) => json!({ "ok": v }),
        Err(e) => json!({ "error": e.codigo() }),
    })
}

fn con_nodo(f: impl FnOnce(&Nodo) -> crate::Result<Value>) -> *mut c_char {
    let guard = NODO.lock().unwrap_or_else(|p| p.into_inner());
    resultado(guard.as_ref().ok_or(crate::Error::Inactivo).and_then(f))
}

/// Abre la identidad en `dir` y empieza a atender en `ip`. Idempotente con la
/// misma IP; con otra (cambio de red) cierra el nodo anterior y abre uno nuevo.
#[unsafe(no_mangle)]
pub extern "C" fn nbm_iniciar(
    dir: *const c_char,
    etiqueta: *const c_char,
    ip: *const c_char,
) -> *mut c_char {
    let mut guard = NODO.lock().unwrap_or_else(|p| p.into_inner());
    let (Some(dir), Some(etiqueta), Some(ip)) = (texto(dir), texto(etiqueta), texto(ip)) else {
        return resultado(Err(crate::Error::Entrada));
    };
    if let Some(n) = guard.as_ref() {
        if n.ip() == ip {
            n.reconectar_todos();
            return resultado(Ok(json!({ "huella": n.huella() })));
        }
        *guard = None;
    }
    resultado(Nodo::iniciar(Path::new(&dir), &etiqueta, &ip).map(|n| {
        n.reconectar_todos();
        let h = n.huella().to_owned();
        *guard = Some(n);
        json!({ "huella": h })
    }))
}

#[unsafe(no_mangle)]
pub extern "C" fn nbm_estado() -> *mut c_char {
    con_nodo(|n| serde_json::to_value(n.estado()).map_err(|_| crate::Error::Entrada))
}

#[unsafe(no_mangle)]
pub extern "C" fn nbm_unir(uri: *const c_char) -> *mut c_char {
    let uri = texto(uri);
    con_nodo(|n| {
        n.unir(uri.as_deref().ok_or(crate::Error::Entrada)?)
            .map(|()| Value::Null)
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn nbm_decidir(aceptar: bool) -> *mut c_char {
    con_nodo(|n| n.decidir(aceptar).map(|()| Value::Null))
}

#[unsafe(no_mangle)]
pub extern "C" fn nbm_cerrar_emparejamiento() -> *mut c_char {
    con_nodo(|n| {
        n.cerrar_emparejamiento();
        Ok(Value::Null)
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn nbm_reconectar(id: *const c_char) -> *mut c_char {
    let id = texto(id);
    con_nodo(|n| match id.as_deref() {
        Some(id) => n.reconectar(id).map(|()| Value::Null),
        None => {
            n.reconectar_todos();
            Ok(Value::Null)
        }
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn nbm_olvidar(id: *const c_char) -> *mut c_char {
    let id = texto(id);
    con_nodo(|n| {
        n.olvidar(id.as_deref().ok_or(crate::Error::Entrada)?)
            .map(|()| Value::Null)
    })
}

/// Libera una cadena devuelta por cualquier `nbm_*`.
///
/// # Safety
///
/// `p` debe venir de una función `nbm_*` y liberarse una sola vez.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn nbm_liberar(p: *mut c_char) {
    if !p.is_null() {
        // SAFETY: lo creó `CString::into_raw` en `salida`.
        drop(unsafe { CString::from_raw(p) });
    }
}
