//! Invitaciones `nbmesh:v1:` del PC, con las mismas reglas que su decodificador.

use crate::{Error, Result, ahora, ip_local};
use base64::{Engine, engine::general_purpose::URL_SAFE_NO_PAD};
use serde::Deserialize;
use std::net::SocketAddr;
use zeroize::Zeroizing;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Crudo {
    version: u8,
    id: String,
    code: String,
    fingerprint: String,
    address: String,
    expires_at: u64,
}

pub struct Invitacion {
    pub id: String,
    pub secreto: Zeroizing<String>,
    pub huella: String,
    pub direccion: SocketAddr,
    pub caduca: u64,
}

pub fn huella_valida(s: &str) -> bool {
    s.len() == 64
        && s.bytes()
            .all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

impl Invitacion {
    pub fn leer(uri: &str) -> Result<Self> {
        let uri = uri.trim();
        if uri.len() > 2048 {
            return Err(Error::Entrada);
        }
        let bytes = Zeroizing::new(
            URL_SAFE_NO_PAD
                .decode(uri.strip_prefix("nbmesh:v1:").ok_or(Error::Entrada)?)
                .map_err(|_| Error::Entrada)?,
        );
        let c: Crudo = serde_json::from_slice(&bytes).map_err(|_| Error::Entrada)?;
        let direccion: SocketAddr = c.address.parse().map_err(|_| Error::Entrada)?;
        if c.version != 1
            || c.id.len() != 32
            || c.code.len() != 32
            || !huella_valida(&c.fingerprint)
            || !ip_local(direccion.ip())
            || direccion.port() == 0
        {
            return Err(Error::Entrada);
        }
        if c.expires_at <= ahora() || c.expires_at > ahora() + 120 {
            return Err(Error::Caducada);
        }
        Ok(Self {
            id: c.id,
            secreto: Zeroizing::new(c.code),
            huella: c.fingerprint,
            direccion,
            caduca: c.expires_at,
        })
    }
}
