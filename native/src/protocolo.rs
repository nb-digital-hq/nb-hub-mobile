//! Los mensajes de NB Mesh v1, enmarcados con su longitud (u32, como mucho 4 KiB),
//! y el código de verificación derivado del exportador de claves de TLS 1.3.

use crate::{Error, Result};
use serde::{Deserialize, Serialize};
use std::time::Duration;
use tokio::{
    io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt},
    time::timeout,
};

/// Ámbito concedido a un vínculo. NB Hub solo implementa la presencia.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Ambito {
    pub app: String,
    pub capability: String,
}

impl Ambito {
    pub fn presencia() -> Self {
        Self {
            app: "nb.hub".into(),
            capability: "mesh.presence".into(),
        }
    }
}

pub fn ambitos_validos(a: &[Ambito]) -> bool {
    a.len() <= 1 && a.iter().all(|s| *s == Ambito::presencia())
}

pub fn interseccion(a: &[Ambito], b: &[Ambito]) -> Vec<Ambito> {
    a.iter().filter(|s| b.contains(s)).cloned().collect()
}

#[derive(Debug, Serialize, Deserialize)]
#[serde(tag = "kind", deny_unknown_fields)]
pub enum Wire {
    Join {
        version: u8,
        id: String,
        code: String,
        label: String,
        port: u16,
    },
    Resume {
        version: u8,
        port: u16,
    },
    Challenge {
        id: String,
        label: String,
    },
    Decision {
        scopes: Option<Vec<Ambito>>,
    },
    Authorized {
        scopes: Vec<Ambito>,
    },
    Ready,
    Ping {
        sequence: u64,
    },
    Pong {
        sequence: u64,
    },
    Error {
        code: String,
    },
}

pub async fn enviar<S: AsyncWrite + Unpin>(s: &mut S, m: &Wire) -> Result<()> {
    let bytes = zeroize::Zeroizing::new(serde_json::to_vec(m).map_err(|_| Error::Entrada)?);
    if bytes.len() > 4096 {
        return Err(Error::Limite);
    }
    timeout(Duration::from_secs(5), async {
        s.write_u32(bytes.len() as u32).await?;
        s.write_all(&bytes).await?;
        s.flush().await
    })
    .await
    .map_err(|_| Error::Red)?
    .map_err(|_| Error::Red)
}

pub async fn recibir<S: AsyncRead + Unpin>(s: &mut S) -> Result<Wire> {
    timeout(Duration::from_secs(15), async {
        let n = s.read_u32().await.map_err(|_| Error::Red)? as usize;
        if !(2..=4096).contains(&n) {
            return Err(Error::Limite);
        }
        let mut bytes = zeroize::Zeroizing::new(vec![0; n]);
        s.read_exact(&mut bytes).await.map_err(|_| Error::Red)?;
        let m: Wire = serde_json::from_slice(&bytes).map_err(|_| Error::Entrada)?;
        if let Wire::Error { code } = m {
            return Err(Error::remoto(&code));
        }
        Ok(m)
    })
    .await
    .map_err(|_| Error::Red)?
}

/// Seis dígitos derivados de la sesión TLS y del identificador del emparejamiento.
/// Los dos extremos lo calculan por su cuenta: si coinciden, no hay nadie en medio.
pub fn codigo(material: Result<[u8; 32]>) -> Result<String> {
    let m = material?;
    let n = u32::from_be_bytes([m[0], m[1], m[2], m[3]]);
    Ok(format!("{:06}", n % 1_000_000))
}

pub const ETIQUETA_EXPORTADOR: &[u8] = b"EXPORTER-NB-Mesh-pairing-v1";
