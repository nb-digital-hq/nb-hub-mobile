//! Lo que el teléfono recuerda: su clave (solo legible por la app) y los equipos
//! vinculados. Se escribe a un temporal y se renombra, para no dejar medio archivo.

use crate::{Error, Result, protocolo::Ambito};
use serde::{Deserialize, Serialize};
use std::{
    fs,
    io::Write,
    path::{Path, PathBuf},
};
use zeroize::Zeroizing;

#[derive(Clone, Debug, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct Par {
    pub id: String,
    pub label: String,
    pub address: String,
    pub scopes: Vec<Ambito>,
    pub paired_at: u64,
    pub last_seen: Option<u64>,
}

pub struct Almacen {
    dir: PathBuf,
}

fn escribir(ruta: &Path, bytes: &[u8]) -> Result<()> {
    let tmp = ruta.with_extension("tmp");
    let mut opciones = fs::OpenOptions::new();
    opciones.write(true).create(true).truncate(true);
    #[cfg(unix)]
    {
        use std::os::unix::fs::OpenOptionsExt;
        opciones.mode(0o600);
    }
    let mut f = opciones.open(&tmp).map_err(|_| Error::Almacen)?;
    f.write_all(bytes).map_err(|_| Error::Almacen)?;
    f.sync_all().map_err(|_| Error::Almacen)?;
    fs::rename(&tmp, ruta).map_err(|_| Error::Almacen)
}

impl Almacen {
    pub fn abrir(dir: &Path) -> Result<Self> {
        fs::create_dir_all(dir).map_err(|_| Error::Almacen)?;
        Ok(Self {
            dir: dir.to_path_buf(),
        })
    }

    pub fn clave(&self) -> Result<Zeroizing<Vec<u8>>> {
        let ruta = self.dir.join("identidad.pk8");
        match fs::read(&ruta) {
            Ok(b) => Ok(Zeroizing::new(b)),
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => {
                let nueva = crate::identidad::Identidad::generar()?;
                escribir(&ruta, &nueva)?;
                Ok(nueva)
            }
            Err(_) => Err(Error::Almacen),
        }
    }

    pub fn pares(&self) -> Vec<Par> {
        fs::read(self.dir.join("pares.json"))
            .ok()
            .and_then(|b| serde_json::from_slice(&b).ok())
            .unwrap_or_default()
    }

    pub fn guardar(&self, pares: &[Par]) -> Result<()> {
        let b = serde_json::to_vec(pares).map_err(|_| Error::Almacen)?;
        escribir(&self.dir.join("pares.json"), &b)
    }
}
