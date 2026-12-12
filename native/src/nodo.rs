//! El nodo del teléfono. Se une a un PC con su invitación (nunca crea
//! invitaciones), reanuda los vínculos guardados y atiende las reanudaciones que
//! el PC inicia mientras la app está abierta.

use crate::{
    Error, Result, ahora,
    almacen::{Almacen, Par},
    etiqueta_valida,
    identidad::{ALPN, Identidad, huella_de},
    invitacion::Invitacion,
    ip_local,
    protocolo::{
        Ambito, ETIQUETA_EXPORTADOR, Wire, ambitos_validos, codigo, enviar, interseccion, recibir,
    },
};
use serde::Serialize;
use std::{
    collections::HashMap,
    net::SocketAddr,
    path::Path,
    sync::{Arc, Mutex},
    time::Duration,
};
use tokio::{
    io::{AsyncRead, AsyncWrite},
    net::{TcpListener, TcpStream},
    runtime::Runtime,
    task::AbortHandle,
    time::{sleep, timeout},
};
use tokio_rustls::{TlsAcceptor, TlsConnector};

/// Cada cuánto se reintenta reanudar un vínculo caído mientras la app está abierta.
pub const REINTENTO: Duration = Duration::from_secs(8);

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum Fase {
    Conectando,
    Confirmar,
    Esperando,
    Vinculado,
    Error,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct Emparejamiento {
    pub fase: Fase,
    pub huella: String,
    pub codigo: Option<String>,
    pub equipo: Option<String>,
    pub error: Option<String>,
    #[serde(skip)]
    decision: Option<bool>,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ParVisible {
    #[serde(flatten)]
    pub par: Par,
    pub online: bool,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct EstadoPublico {
    pub huella: String,
    pub etiqueta: String,
    pub puerto: u16,
    pub pares: Vec<ParVisible>,
    pub emparejamiento: Option<Emparejamiento>,
    pub revision: u64,
}

#[derive(Default)]
struct Estado {
    pares: Vec<Par>,
    sesiones: HashMap<String, AbortHandle>,
    en_linea: HashMap<String, bool>,
    emparejamiento: Option<Emparejamiento>,
    /// La tarea del emparejamiento en curso, para cancelarlo al salir.
    union: Option<AbortHandle>,
    revision: u64,
}

struct Interno {
    identidad: Identidad,
    almacen: Almacen,
    etiqueta: String,
    puerto: u16,
    reintento: Duration,
    estado: Mutex<Estado>,
}

impl Interno {
    fn con<T>(&self, f: impl FnOnce(&mut Estado) -> T) -> T {
        let mut e = self.estado.lock().unwrap_or_else(|p| p.into_inner());
        e.revision = e.revision.wrapping_add(1);
        f(&mut e)
    }

    fn fase(&self, fase: Fase, error: Option<Error>) {
        self.con(|e| {
            if let Some(p) = e.emparejamiento.as_mut() {
                p.fase = fase;
                p.error = error.map(|x| x.codigo().to_owned());
            }
        });
    }

    fn confiable(&self, id: &str) -> Option<Par> {
        self.con(|e| e.pares.iter().find(|p| p.id == id).cloned())
    }

    fn guardar_par(&self, par: Par) -> Result<()> {
        let pares = self.con(|e| {
            e.pares.retain(|p| p.id != par.id);
            e.pares.push(par);
            e.pares.clone()
        });
        self.almacen.guardar(&pares)
    }

    fn conectado(&self, id: &str, si: bool) {
        let pares = self.con(|e| {
            e.en_linea.insert(id.to_owned(), si);
            if let Some(p) = e.pares.iter_mut().find(|p| p.id == id) {
                p.last_seen = Some(ahora());
            }
            e.pares.clone()
        });
        let _ = self.almacen.guardar(&pares);
    }
}

pub struct Nodo {
    interno: Arc<Interno>,
    rt: Option<Runtime>,
    /// IP en la que atiende; si la wifi cambia, el nodo se reabre en la nueva.
    ip: String,
}

impl Drop for Nodo {
    fn drop(&mut self) {
        if let Some(rt) = self.rt.take() {
            rt.shutdown_background();
        }
    }
}

fn exportar(c: &rustls::ClientConnection, id: &str) -> Result<[u8; 32]> {
    c.export_keying_material([0_u8; 32], ETIQUETA_EXPORTADOR, Some(id.as_bytes()))
        .map_err(|_| Error::Cripto)
}

impl Nodo {
    /// Abre (o crea) la identidad en `dir` y empieza a atender reanudaciones en
    /// `ip_escucha` (la IP del teléfono en la wifi; el puerto lo elige el sistema).
    pub fn iniciar(dir: &Path, etiqueta: &str, ip_escucha: &str) -> Result<Self> {
        Self::iniciar_con_reintento(dir, etiqueta, ip_escucha, REINTENTO)
    }

    /// Como [`Nodo::iniciar`], con otro intervalo de reintento (las pruebas lo acortan).
    pub fn iniciar_con_reintento(
        dir: &Path,
        etiqueta: &str,
        ip_escucha: &str,
        reintento: Duration,
    ) -> Result<Self> {
        if !etiqueta_valida(etiqueta) {
            return Err(Error::Entrada);
        }
        let almacen = Almacen::abrir(dir)?;
        let identidad = Identidad::desde(almacen.clave()?)?;
        let rt = tokio::runtime::Builder::new_multi_thread()
            .worker_threads(2)
            .thread_name("nb-mesh")
            .enable_all()
            .build()
            .map_err(|_| Error::Red)?;
        let ip: std::net::IpAddr = ip_escucha.parse().map_err(|_| Error::Entrada)?;
        // Sin `block_on`: quien llama puede estar ya dentro de otro runtime.
        let oyente = std::net::TcpListener::bind(SocketAddr::new(ip, 0)).map_err(|_| Error::Red)?;
        oyente.set_nonblocking(true).map_err(|_| Error::Red)?;
        let oyente = {
            let _dentro = rt.enter();
            TcpListener::from_std(oyente).map_err(|_| Error::Red)?
        };
        let puerto = oyente.local_addr().map_err(|_| Error::Red)?.port();
        let pares = almacen.pares();
        let interno = Arc::new(Interno {
            identidad,
            almacen,
            etiqueta: etiqueta.trim().to_owned(),
            puerto,
            reintento,
            estado: Mutex::new(Estado {
                pares,
                ..Estado::default()
            }),
        });
        rt.spawn(escuchar(interno.clone(), oyente));
        rt.spawn(vigilar(interno.clone()));
        Ok(Self {
            interno,
            rt: Some(rt),
            ip: ip_escucha.to_owned(),
        })
    }

    fn rt(&self) -> &Runtime {
        self.rt.as_ref().expect("runtime activo")
    }

    pub fn ip(&self) -> &str {
        &self.ip
    }

    pub fn huella(&self) -> &str {
        &self.interno.identidad.huella
    }

    pub fn estado(&self) -> EstadoPublico {
        let i = &self.interno;
        let e = i.estado.lock().unwrap_or_else(|p| p.into_inner());
        EstadoPublico {
            huella: i.identidad.huella.clone(),
            etiqueta: i.etiqueta.clone(),
            puerto: i.puerto,
            pares: e
                .pares
                .iter()
                .map(|p| ParVisible {
                    online: e.en_linea.get(&p.id).copied().unwrap_or(false),
                    par: p.clone(),
                })
                .collect(),
            emparejamiento: e.emparejamiento.clone(),
            revision: e.revision,
        }
    }

    /// Lee la invitación y empieza el emparejamiento en segundo plano.
    pub fn unir(&self, uri: &str) -> Result<()> {
        let inv = Invitacion::leer(uri)?;
        let i = self.interno.clone();
        let ocupado = i.con(|e| {
            if e.emparejamiento.as_ref().is_some_and(|p| {
                matches!(p.fase, Fase::Conectando | Fase::Confirmar | Fase::Esperando)
            }) {
                return true;
            }
            e.emparejamiento = Some(Emparejamiento {
                fase: Fase::Conectando,
                huella: inv.huella.clone(),
                codigo: None,
                equipo: None,
                error: None,
                decision: None,
            });
            false
        });
        if ocupado {
            return Err(Error::Ocupado);
        }
        let tarea = self.rt().spawn({
            let i = i.clone();
            async move {
                if let Err(e) = unirse(i.clone(), inv).await {
                    i.fase(Fase::Error, Some(e));
                }
            }
        });
        i.con(|e| e.union = Some(tarea.abort_handle()));
        Ok(())
    }

    /// La persona compara el código con el del PC y acepta o rechaza.
    pub fn decidir(&self, aceptar: bool) -> Result<()> {
        self.interno.con(|e| {
            let p = e.emparejamiento.as_mut().ok_or(Error::Inactivo)?;
            if p.fase != Fase::Confirmar {
                return Err(Error::Inactivo);
            }
            p.decision = Some(aceptar);
            p.fase = if aceptar {
                Fase::Esperando
            } else {
                Fase::Error
            };
            if !aceptar {
                p.error = Some(Error::Rechazado.codigo().into());
            }
            Ok(())
        })
    }

    /// Olvida el último emparejamiento al cerrar su pantalla. Si seguía en curso
    /// (conectando, comparando el código o esperando al PC) se cancela: salir no
    /// debe dejar bloqueado el siguiente escaneo con `MESH_BUSY`.
    pub fn cerrar_emparejamiento(&self) {
        self.interno.con(|e| {
            if e.emparejamiento
                .as_ref()
                .is_some_and(|p| p.fase != Fase::Vinculado)
                && let Some(tarea) = e.union.take()
            {
                tarea.abort();
            }
            e.union = None;
            e.emparejamiento = None;
        });
    }

    /// Reanuda el vínculo con un equipo guardado, si no está ya en línea.
    pub fn reconectar(&self, id: &str) -> Result<()> {
        iniciar_reanudacion(&self.interno, self.rt().handle(), id)
    }

    /// Reanuda todos los vínculos guardados.
    pub fn reconectar_todos(&self) {
        let ids: Vec<String> = self
            .interno
            .con(|e| e.pares.iter().map(|p| p.id.clone()).collect());
        for id in ids {
            let _ = self.reconectar(&id);
        }
    }

    /// Retira la confianza en un equipo y corta su sesión.
    pub fn olvidar(&self, id: &str) -> Result<()> {
        let pares = self.interno.con(|e| {
            if let Some(t) = e.sesiones.remove(id) {
                t.abort();
            }
            e.en_linea.remove(id);
            e.pares.retain(|p| p.id != id);
            e.pares.clone()
        });
        self.interno.almacen.guardar(&pares)
    }
}

async fn conectar(
    i: &Interno,
    dir: SocketAddr,
    huella: String,
) -> Result<tokio_rustls::client::TlsStream<TcpStream>> {
    if !ip_local(dir.ip()) || dir.port() == 0 {
        return Err(Error::Entrada);
    }
    let tcp = timeout(Duration::from_secs(5), TcpStream::connect(dir))
        .await
        .map_err(|_| Error::Red)?
        .map_err(|_| Error::Red)?;
    tcp.set_nodelay(true).map_err(|_| Error::Red)?;
    let conector = TlsConnector::from(i.identidad.cliente(huella)?);
    let nombre =
        rustls::pki_types::ServerName::try_from("nb-mesh.local").map_err(|_| Error::Cripto)?;
    let s = timeout(Duration::from_secs(5), conector.connect(nombre, tcp))
        .await
        .map_err(|_| Error::Red)?
        .map_err(
            |e| match e.get_ref().and_then(|x| x.downcast_ref::<rustls::Error>()) {
                Some(rustls::Error::InvalidCertificate(
                    rustls::CertificateError::ApplicationVerificationFailure,
                )) => Error::IdentidadCambiada,
                Some(rustls::Error::InvalidCertificate(_)) => Error::Desconfianza,
                _ => Error::Red,
            },
        )?;
    if s.get_ref().1.alpn_protocol() != Some(ALPN) {
        return Err(Error::Desconfianza);
    }
    Ok(s)
}

async fn unirse(i: Arc<Interno>, inv: Invitacion) -> Result<()> {
    let mut s = conectar(&i, inv.direccion, inv.huella.clone()).await?;
    let id_pc = inv.huella.clone();
    enviar(
        &mut s,
        &Wire::Join {
            version: 1,
            id: inv.id.clone(),
            code: inv.secreto.to_string(),
            label: i.etiqueta.clone(),
            port: i.puerto,
        },
    )
    .await?;
    let Wire::Challenge { id, label } = recibir(&mut s).await? else {
        return Err(Error::Entrada);
    };
    if id.len() != 32 || !etiqueta_valida(&label) {
        return Err(Error::Entrada);
    }
    let sas = codigo(exportar(s.get_ref().1, &id))?;
    i.con(|e| {
        if let Some(p) = e.emparejamiento.as_mut() {
            p.fase = Fase::Confirmar;
            p.codigo = Some(sas);
            p.equipo = Some(label.clone());
        }
    });
    loop {
        let Wire::Decision { scopes: remoto } = recibir(&mut s).await? else {
            return Err(Error::Entrada);
        };
        if remoto.as_ref().is_some_and(|a| !ambitos_validos(a)) {
            return Err(Error::Ambitos);
        }
        if inv.caduca + 300 < ahora() {
            return Err(Error::Caducada);
        }
        let local: Option<Vec<Ambito>> =
            match i.con(|e| e.emparejamiento.as_ref().and_then(|p| p.decision)) {
                Some(true) => Some(vec![Ambito::presencia()]),
                Some(false) => return Err(Error::Rechazado),
                None => None,
            };
        enviar(
            &mut s,
            &Wire::Decision {
                scopes: local.clone(),
            },
        )
        .await?;
        if let (Some(local), Some(remoto)) = (local, remoto) {
            let Wire::Authorized { scopes } = recibir(&mut s).await? else {
                return Err(Error::Entrada);
            };
            if scopes != interseccion(&local, &remoto) {
                return Err(Error::Ambitos);
            }
            i.guardar_par(Par {
                id: id_pc.clone(),
                label: label.clone(),
                address: inv.direccion.to_string(),
                scopes,
                paired_at: ahora(),
                last_seen: Some(ahora()),
            })?;
            enviar(&mut s, &Wire::Ready).await?;
            if !matches!(recibir(&mut s).await?, Wire::Ready) {
                return Err(Error::Entrada);
            }
            i.fase(Fase::Vinculado, None);
            break;
        }
    }
    sesion(&i, &mut s, &id_pc, true).await
}

/// Mientras la app está abierta, reanuda los vínculos que se cayeron (el PC se
/// cerró, cambió de red o reinició NB Hub). Solo con la huella ya fijada: un
/// reintento nunca vincula un equipo nuevo.
async fn vigilar(i: Arc<Interno>) {
    // El primer intento es inmediato: al abrir la app los equipos emparejados
    // no deben quedarse «Sin conexión» hasta el primer reintento.
    loop {
        let ids: Vec<String> = i.con(|e| e.pares.iter().map(|p| p.id.clone()).collect());
        for id in ids {
            let _ = iniciar_reanudacion(&i, &tokio::runtime::Handle::current(), &id);
        }
        sleep(i.reintento).await;
    }
}

fn iniciar_reanudacion(i: &Arc<Interno>, rt: &tokio::runtime::Handle, id: &str) -> Result<()> {
    i.con(|e| {
        let par = e
            .pares
            .iter()
            .find(|p| p.id == id)
            .ok_or(Error::Desconfianza)?;
        if e.sesiones.contains_key(id) || e.en_linea.get(id) == Some(&true) {
            return Ok(());
        }
        let par = par.clone();
        let i = i.clone();
        let tarea = rt.spawn(async move {
            let _ = reanudar(i, par).await;
        });
        e.sesiones.insert(id.to_owned(), tarea.abort_handle());
        Ok(())
    })
}

async fn reanudar(i: Arc<Interno>, par: Par) -> Result<()> {
    let r = async {
        let dir: SocketAddr = par.address.parse().map_err(|_| Error::Entrada)?;
        let mut s = conectar(&i, dir, par.id.clone()).await?;
        enviar(
            &mut s,
            &Wire::Resume {
                version: 1,
                port: i.puerto,
            },
        )
        .await?;
        if !matches!(recibir(&mut s).await?, Wire::Ready) {
            return Err(Error::Desconfianza);
        }
        sesion(&i, &mut s, &par.id, true).await
    }
    .await;
    i.con(|e| {
        e.sesiones.remove(&par.id);
    });
    if r == Err(Error::Revocado) {
        // El PC retiró la confianza: el teléfono también la retira.
        let pares = i.con(|e| {
            e.pares.retain(|p| p.id != par.id);
            e.pares.clone()
        });
        let _ = i.almacen.guardar(&pares);
    }
    r
}

/// Latido de la sesión: quien la inicia envía `Ping` cada diez segundos.
async fn sesion<S: AsyncRead + AsyncWrite + Unpin>(
    i: &Interno,
    s: &mut S,
    id: &str,
    iniciador: bool,
) -> Result<()> {
    i.conectado(id, true);
    let r = latido(i, s, id, iniciador).await;
    i.conectado(id, false);
    r
}

async fn latido<S: AsyncRead + AsyncWrite + Unpin>(
    i: &Interno,
    s: &mut S,
    id: &str,
    iniciador: bool,
) -> Result<()> {
    let mut secuencia = 0_u64;
    loop {
        i.confiable(id).ok_or(Error::Revocado)?;
        if iniciador {
            secuencia = secuencia.checked_add(1).ok_or(Error::Limite)?;
            enviar(
                s,
                &Wire::Ping {
                    sequence: secuencia,
                },
            )
            .await?;
            if !matches!(recibir(s).await?, Wire::Pong { sequence: n } if n == secuencia) {
                return Err(Error::Desconfianza);
            }
            i.conectado(id, true);
            tokio::select! {
                m = recibir(s) => { m?; return Err(Error::Desconfianza); }
                _ = sleep(Duration::from_secs(10)) => {}
            }
        } else {
            let Wire::Ping { sequence: n } = recibir(s).await? else {
                return Err(Error::Desconfianza);
            };
            if n != secuencia + 1 {
                return Err(Error::Desconfianza);
            }
            secuencia = n;
            i.conectado(id, true);
            enviar(
                s,
                &Wire::Pong {
                    sequence: secuencia,
                },
            )
            .await?;
        }
    }
}

/// Atiende solo reanudaciones de equipos ya vinculados: el teléfono no acepta
/// invitaciones entrantes.
async fn escuchar(i: Arc<Interno>, oyente: TcpListener) {
    let Ok(config) = i.identidad.servidor() else {
        return;
    };
    let aceptor = TlsAcceptor::from(config);
    loop {
        let Ok((tcp, remoto)) = oyente.accept().await else {
            continue;
        };
        if !ip_local(remoto.ip()) {
            continue;
        }
        let (i, aceptor) = (i.clone(), aceptor.clone());
        tokio::spawn(async move {
            let Ok(Ok(mut s)) = timeout(Duration::from_secs(5), aceptor.accept(tcp)).await else {
                return;
            };
            let _ = atender(&i, &mut s, remoto).await;
        });
    }
}

async fn atender(
    i: &Arc<Interno>,
    s: &mut tokio_rustls::server::TlsStream<TcpStream>,
    remoto: SocketAddr,
) -> Result<()> {
    let conexion = s.get_ref().1;
    if conexion.alpn_protocol() != Some(ALPN) {
        return Err(Error::Desconfianza);
    }
    let cert = conexion
        .peer_certificates()
        .and_then(|c| c.first())
        .ok_or(Error::Desconfianza)?;
    let id = huella_de(cert).map_err(|_| Error::Desconfianza)?;
    let Some(_) = i.confiable(&id) else {
        let _ = enviar(
            s,
            &Wire::Error {
                code: Error::Desconfianza.codigo().into(),
            },
        )
        .await;
        return Err(Error::Desconfianza);
    };
    match recibir(s).await? {
        Wire::Resume { version: 1, port } if port > 0 => {
            if i.con(|e| e.en_linea.get(&id).copied().unwrap_or(false)) {
                let _ = enviar(
                    s,
                    &Wire::Error {
                        code: Error::YaConectado.codigo().into(),
                    },
                )
                .await;
                return Err(Error::YaConectado);
            }
            let pares = i.con(|e| {
                if let Some(p) = e.pares.iter_mut().find(|p| p.id == id) {
                    p.address = SocketAddr::new(remoto.ip(), port).to_string();
                }
                e.pares.clone()
            });
            i.almacen.guardar(&pares)?;
            enviar(s, &Wire::Ready).await?;
            sesion(i, s, &id, false).await
        }
        _ => {
            let _ = enviar(
                s,
                &Wire::Error {
                    code: Error::InvitacionInvalida.codigo().into(),
                },
            )
            .await;
            Err(Error::Entrada)
        }
    }
}
