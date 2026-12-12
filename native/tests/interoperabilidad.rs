//! El teléfono contra el nodo NB Mesh real del PC (el crate `nb-mesh` de NB Hub):
//! mismo handshake, mismo código de seis dígitos, consentimiento de los dos lados
//! y reflejo inmediato del vínculo y de su retirada.

use nb_hub_mesh::nodo::{EstadoPublico, Fase, Nodo};
use nb_mesh::Manager;
use nb_protocol::mesh::{MeshCommand, MeshReply, MeshStatus, Scope};
use std::time::{Duration, Instant};

fn carpeta() -> tempfile::TempDir {
    let d = tempfile::tempdir().unwrap();
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        std::fs::set_permissions(d.path(), std::fs::Permissions::from_mode(0o700)).unwrap();
    }
    d
}

async fn pc(raiz: &std::path::Path, port: u16) -> Manager {
    let mut m = Manager::default();
    m.configure(raiz.to_path_buf()).unwrap();
    arrancar(&mut m, port).await;
    m
}

async fn arrancar(m: &mut Manager, port: u16) {
    let r = m
        .command(MeshCommand::Start {
            listen_ip: "127.0.0.1".into(),
            port,
            label: "PC de prueba".into(),
            discovery: false,
            ephemeral: true,
        })
        .await;
    assert!(!matches!(r, MeshReply::Error { .. }));
}

async fn invitar(m: &mut Manager) -> String {
    match m
        .command(MeshCommand::CreateInvitation { ttl_seconds: 60 })
        .await
    {
        MeshReply::Invitation { uri, .. } => uri,
        _ => panic!("sin invitación"),
    }
}

fn estado_pc(m: &Manager) -> MeshStatus {
    m.status().unwrap()
}

async fn esperar<T>(mut f: impl FnMut() -> Option<T>) -> T {
    let limite = Instant::now() + Duration::from_secs(20);
    loop {
        if let Some(v) = f() {
            return v;
        }
        assert!(Instant::now() < limite, "tiempo agotado");
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
}

fn fase(t: &Nodo) -> Option<Fase> {
    t.estado().emparejamiento.map(|p| p.fase)
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn el_telefono_se_vincula_con_el_pc_con_el_mismo_codigo_y_los_dos_lo_reflejan() {
    let (d_pc, d_tel) = (carpeta(), carpeta());
    let mut m = pc(d_pc.path(), 0).await;
    let uri = invitar(&mut m).await;
    let tel = Nodo::iniciar_con_reintento(
        d_tel.path(),
        "Teléfono de prueba",
        "127.0.0.1",
        Duration::from_millis(200),
    )
    .unwrap();
    tel.unir(&uri).unwrap();

    let codigo_tel = esperar(|| {
        tel.estado()
            .emparejamiento
            .filter(|p| p.fase == Fase::Confirmar)
            .and_then(|p| p.codigo)
    })
    .await;
    let pendiente = esperar(|| estado_pc(&m).pending.into_iter().next()).await;
    // El código de seis dígitos sale de la sesión TLS de cada lado y coincide.
    assert_eq!(codigo_tel.len(), 6);
    assert_eq!(pendiente.code, codigo_tel);
    assert_eq!(pendiente.peer_id, tel.huella());
    assert_eq!(pendiente.label, "Teléfono de prueba");

    tel.decidir(true).unwrap();
    let r = m
        .command(MeshCommand::Confirm {
            pair_id: pendiente.id.clone(),
            code: pendiente.code.clone(),
            accept: true,
            scopes: vec![Scope::presence()],
        })
        .await;
    assert!(matches!(r, MeshReply::Ack | MeshReply::Status(_)));

    esperar(|| (fase(&tel) == Some(Fase::Vinculado)).then_some(())).await;
    let huella_pc = estado_pc(&m).identity.unwrap();
    esperar(|| {
        let e: EstadoPublico = tel.estado();
        e.pares
            .iter()
            .any(|p| p.par.id == huella_pc && p.online)
            .then_some(())
    })
    .await;
    esperar(|| {
        estado_pc(&m)
            .peers
            .iter()
            .any(|p| p.id == tel.huella() && p.online && !p.revoked)
            .then_some(())
    })
    .await;

    // Persistido en el teléfono: otro arranque con la misma carpeta lo recuerda.
    let guardado = std::fs::read_to_string(d_tel.path().join("pares.json")).unwrap();
    assert!(guardado.contains(&huella_pc));
    assert!(guardado.contains("mesh.presence"));

    let direccion: std::net::SocketAddr = estado_pc(&m).listen_address.unwrap().parse().unwrap();
    m.stop().await;
    esperar(|| (tel.estado().pares.len() == 1 && !tel.estado().pares[0].online).then_some(()))
        .await;
    arrancar(&mut m, direccion.port()).await;
    assert_eq!(estado_pc(&m).identity.as_deref(), Some(huella_pc.as_str()));
    esperar(|| {
        tel.estado()
            .pares
            .iter()
            .any(|p| p.par.id == huella_pc && p.online)
            .then_some(())
    })
    .await;

    // Retirar la confianza en el PC corta la sesión del teléfono al momento.
    let r = m
        .command(MeshCommand::Revoke {
            peer_id: tel.huella().to_owned(),
        })
        .await;
    assert!(!matches!(r, MeshReply::Error { .. }));
    esperar(|| tel.estado().pares.iter().all(|p| !p.online).then_some(())).await;
    m.stop().await;
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn rechazar_en_el_telefono_no_deja_confianza_en_ningun_lado() {
    let (d_pc, d_tel) = (carpeta(), carpeta());
    let mut m = pc(d_pc.path(), 0).await;
    let uri = invitar(&mut m).await;
    let tel = Nodo::iniciar(d_tel.path(), "Teléfono", "127.0.0.1").unwrap();
    tel.unir(&uri).unwrap();
    esperar(|| (fase(&tel) == Some(Fase::Confirmar)).then_some(())).await;
    tel.decidir(false).unwrap();
    esperar(|| estado_pc(&m).pending.is_empty().then_some(())).await;
    assert!(estado_pc(&m).peers.is_empty());
    assert!(tel.estado().pares.is_empty());
    m.stop().await;
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn una_huella_que_no_es_la_del_pc_corta_antes_de_enviar_el_secreto() {
    let (d_pc, d_tel) = (carpeta(), carpeta());
    let mut m = pc(d_pc.path(), 0).await;
    let uri = invitar(&mut m).await;
    // Cambia la huella anunciada por otra válida: el certificado del PC no la tiene.
    use base64::{Engine, engine::general_purpose::URL_SAFE_NO_PAD};
    let mut v: serde_json::Value = serde_json::from_slice(
        &URL_SAFE_NO_PAD
            .decode(uri.strip_prefix("nbmesh:v1:").unwrap())
            .unwrap(),
    )
    .unwrap();
    v["fingerprint"] = serde_json::Value::String("ab".repeat(32));
    let falsa = format!(
        "nbmesh:v1:{}",
        URL_SAFE_NO_PAD.encode(serde_json::to_vec(&v).unwrap())
    );
    let tel = Nodo::iniciar(d_tel.path(), "Teléfono", "127.0.0.1").unwrap();
    tel.unir(&falsa).unwrap();
    let error = esperar(|| {
        tel.estado()
            .emparejamiento
            .filter(|p| p.fase == Fase::Error)
            .and_then(|p| p.error)
    })
    .await;
    assert_eq!(error, "MESH_IDENTITY_CHANGED");
    assert!(estado_pc(&m).pending.is_empty());
    m.stop().await;
}

#[test]
fn las_invitaciones_mal_formadas_o_caducadas_se_rechazan() {
    let d = carpeta();
    let tel = Nodo::iniciar(d.path(), "Teléfono", "127.0.0.1").unwrap();
    assert!(tel.unir("nbmesh:v2:abc").is_err());
    assert!(tel.unir("no es una invitación").is_err());
    assert!(tel.estado().emparejamiento.is_none());
}

#[test]
fn la_identidad_se_conserva_entre_arranques_y_su_clave_solo_la_lee_la_app() {
    let d = carpeta();
    let a = Nodo::iniciar(d.path(), "Teléfono", "127.0.0.1")
        .unwrap()
        .huella()
        .to_owned();
    let b = Nodo::iniciar(d.path(), "Teléfono", "127.0.0.1")
        .unwrap()
        .huella()
        .to_owned();
    assert_eq!(a, b);
    assert_eq!(a.len(), 64);
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        let modo = std::fs::metadata(d.path().join("identidad.pk8"))
            .unwrap()
            .permissions()
            .mode();
        assert_eq!(modo & 0o777, 0o600);
    }
}
