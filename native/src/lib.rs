//! NB Mesh en el teléfono: el mismo vínculo cifrado que NB Hub en el PC.
//!
//! TLS 1.3 con identidad Ed25519 anclada por huella, un código de seis dígitos
//! derivado del exportador de claves de la sesión que las dos personas comparan,
//! confirmación de los dos lados y equipos vinculados guardados en el teléfono.
//! Dart lo usa por la ABI de C de [`ffi`]: entradas y salidas en JSON.

pub mod almacen;
pub mod ffi;
pub mod identidad;
pub mod invitacion;
pub mod nodo;
pub mod protocolo;

use std::{
    net::IpAddr,
    time::{SystemTime, UNIX_EPOCH},
};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Error {
    Entrada,
    Caducada,
    Red,
    Limite,
    Cripto,
    Almacen,
    Desconfianza,
    IdentidadCambiada,
    Rechazado,
    Revocado,
    YaConectado,
    Ambitos,
    InvitacionInvalida,
    Inactivo,
    Ocupado,
}

impl Error {
    /// El código estable que entiende la interfaz (los mismos que el PC).
    pub fn codigo(self) -> &'static str {
        match self {
            Self::Entrada => "MESH_INVALID_INPUT",
            Self::Caducada => "MESH_INVITATION_EXPIRED",
            Self::Red => "MESH_NETWORK",
            Self::Limite => "MESH_LIMIT",
            Self::Cripto => "MESH_CRYPTO",
            Self::Almacen => "MESH_STORAGE",
            Self::Desconfianza => "MESH_UNTRUSTED",
            Self::IdentidadCambiada => "MESH_IDENTITY_CHANGED",
            Self::Rechazado => "MESH_REJECTED",
            Self::Revocado => "MESH_REVOKED",
            Self::YaConectado => "MESH_ALREADY_CONNECTED",
            Self::Ambitos => "MESH_SCOPE_UNAVAILABLE",
            Self::InvitacionInvalida => "MESH_INVITATION_INVALID",
            Self::Inactivo => "MESH_NOT_ACTIVE",
            Self::Ocupado => "MESH_BUSY",
        }
    }

    fn remoto(codigo: &str) -> Self {
        match codigo {
            "MESH_REVOKED" => Self::Revocado,
            "MESH_INVITATION_EXPIRED" => Self::Caducada,
            "MESH_INVITATION_INVALID" => Self::InvitacionInvalida,
            "MESH_REJECTED" => Self::Rechazado,
            "MESH_UNTRUSTED" => Self::Desconfianza,
            "MESH_ALREADY_CONNECTED" => Self::YaConectado,
            "MESH_SCOPE_UNAVAILABLE" => Self::Ambitos,
            _ => Self::Red,
        }
    }
}

pub type Result<T> = std::result::Result<T, Error>;

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}

fn ahora() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|t| t.as_secs())
        .unwrap_or(0)
}

fn etiqueta_valida(s: &str) -> bool {
    !s.trim().is_empty() && s.len() <= 80 && !s.chars().any(char::is_control)
}

/// Solo direcciones de la red local: NB Mesh no sale a internet.
fn ip_local(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(ip) => ip.is_loopback() || ip.is_private() || ip.is_link_local(),
        IpAddr::V6(ip) => ip.is_loopback() || ip.is_unique_local() || ip.is_unicast_link_local(),
    }
}
