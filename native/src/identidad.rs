//! Identidad Ed25519 del teléfono y TLS 1.3 con anclaje a clave pública, igual
//! que el nodo de NB Hub en el PC: sin CA, sin TOFU y con ALPN `nb-mesh/1`.

use crate::{Error, Result, hex};
use rcgen::{CertificateParams, KeyPair, PKCS_ED25519};
use rustls::{
    DigitallySignedStruct, DistinguishedName, SignatureScheme,
    client::danger::{HandshakeSignatureValid, ServerCertVerified, ServerCertVerifier},
    pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer, ServerName, UnixTime},
    server::danger::{ClientCertVerified, ClientCertVerifier},
};
use sha2::{Digest, Sha256};
use std::sync::Arc;
use zeroize::Zeroizing;

pub const ALPN: &[u8] = b"nb-mesh/1";

pub struct Identidad {
    pub huella: String,
    cert: CertificateDer<'static>,
    secreto: Zeroizing<Vec<u8>>,
}

impl Identidad {
    /// Una clave nueva, en PKCS#8.
    pub fn generar() -> Result<Zeroizing<Vec<u8>>> {
        let par = KeyPair::generate_for(&PKCS_ED25519).map_err(|_| Error::Cripto)?;
        Ok(Zeroizing::new(par.serialize_der()))
    }

    pub fn desde(secreto: Zeroizing<Vec<u8>>) -> Result<Self> {
        let pk = PrivatePkcs8KeyDer::from(secreto.to_vec());
        let par =
            KeyPair::from_pkcs8_der_and_sign_algo(&pk, &PKCS_ED25519).map_err(|_| Error::Cripto)?;
        let huella = hex(&Sha256::digest(par.public_key_raw()));
        let mut params =
            CertificateParams::new(vec!["nb-mesh.local".into()]).map_err(|_| Error::Cripto)?;
        params.distinguished_name = rcgen::DistinguishedName::new();
        params
            .distinguished_name
            .push(rcgen::DnType::CommonName, "NB Mesh");
        let cert = params
            .self_signed(&par)
            .map_err(|_| Error::Cripto)?
            .der()
            .clone();
        Ok(Self {
            huella,
            cert,
            secreto,
        })
    }

    fn clave(&self) -> PrivateKeyDer<'static> {
        PrivatePkcs8KeyDer::from(self.secreto.to_vec()).into()
    }

    fn proveedor() -> Arc<rustls::crypto::CryptoProvider> {
        Arc::new(rustls::crypto::ring::default_provider())
    }

    /// Cliente que solo acepta el certificado cuya clave tiene la huella esperada.
    pub fn cliente(&self, esperada: String) -> Result<Arc<rustls::ClientConfig>> {
        let mut config = rustls::ClientConfig::builder_with_provider(Self::proveedor())
            .with_protocol_versions(&[&rustls::version::TLS13])
            .map_err(|_| Error::Cripto)?
            .dangerous()
            .with_custom_certificate_verifier(Arc::new(Anclaje(esperada)))
            .with_client_auth_cert(vec![self.cert.clone()], self.clave())
            .map_err(|_| Error::Cripto)?;
        config.alpn_protocols = vec![ALPN.to_vec()];
        config.enable_early_data = false;
        Ok(Arc::new(config))
    }

    /// Servidor para las reconexiones: exige prueba de posesión de la clave del cliente.
    pub fn servidor(&self) -> Result<Arc<rustls::ServerConfig>> {
        let mut config = rustls::ServerConfig::builder_with_provider(Self::proveedor())
            .with_protocol_versions(&[&rustls::version::TLS13])
            .map_err(|_| Error::Cripto)?
            .with_client_cert_verifier(Arc::new(Posesion))
            .with_single_cert(vec![self.cert.clone()], self.clave())
            .map_err(|_| Error::Cripto)?;
        config.alpn_protocols = vec![ALPN.to_vec()];
        config.max_early_data_size = 0;
        Ok(Arc::new(config))
    }
}

/// Huella SHA-256 de la clave Ed25519 de un certificado único y bien formado.
pub fn huella_de(cert: &CertificateDer<'_>) -> std::result::Result<String, rustls::Error> {
    let mal = || rustls::Error::InvalidCertificate(rustls::CertificateError::BadEncoding);
    let (resto, x) = x509_parser::parse_x509_certificate(cert.as_ref()).map_err(|_| mal())?;
    let clave = x.public_key();
    if !resto.is_empty()
        || clave.algorithm.algorithm.to_id_string() != "1.3.101.112"
        || clave.subject_public_key.unused_bits != 0
        || clave.subject_public_key.data.len() != 32
    {
        return Err(mal());
    }
    Ok(hex(&Sha256::digest(clave.subject_public_key.data.as_ref())))
}

fn firma(
    mensaje: &[u8],
    cert: &CertificateDer<'_>,
    dss: &DigitallySignedStruct,
) -> std::result::Result<HandshakeSignatureValid, rustls::Error> {
    if dss.scheme != SignatureScheme::ED25519 {
        return Err(rustls::Error::General("MESH_SIGNATURE_ALGORITHM".into()));
    }
    rustls::crypto::verify_tls13_signature(
        mensaje,
        cert,
        dss,
        &rustls::crypto::ring::default_provider().signature_verification_algorithms,
    )
}

#[derive(Debug)]
struct Anclaje(String);

impl ServerCertVerifier for Anclaje {
    fn verify_server_cert(
        &self,
        cert: &CertificateDer<'_>,
        intermedios: &[CertificateDer<'_>],
        _: &ServerName<'_>,
        _: &[u8],
        _: UnixTime,
    ) -> std::result::Result<ServerCertVerified, rustls::Error> {
        if !intermedios.is_empty() || huella_de(cert)? != self.0 {
            return Err(rustls::Error::InvalidCertificate(
                rustls::CertificateError::ApplicationVerificationFailure,
            ));
        }
        Ok(ServerCertVerified::assertion())
    }
    fn verify_tls12_signature(
        &self,
        _: &[u8],
        _: &CertificateDer<'_>,
        _: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, rustls::Error> {
        Err(rustls::Error::General("MESH_TLS13_REQUIRED".into()))
    }
    fn verify_tls13_signature(
        &self,
        m: &[u8],
        c: &CertificateDer<'_>,
        d: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, rustls::Error> {
        firma(m, c, d)
    }
    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        vec![SignatureScheme::ED25519]
    }
}

#[derive(Debug)]
struct Posesion;

impl ClientCertVerifier for Posesion {
    fn root_hint_subjects(&self) -> &[DistinguishedName] {
        &[]
    }
    fn verify_client_cert(
        &self,
        cert: &CertificateDer<'_>,
        intermedios: &[CertificateDer<'_>],
        _: UnixTime,
    ) -> std::result::Result<ClientCertVerified, rustls::Error> {
        if !intermedios.is_empty() {
            return Err(rustls::Error::InvalidCertificate(
                rustls::CertificateError::BadEncoding,
            ));
        }
        huella_de(cert)?;
        Ok(ClientCertVerified::assertion())
    }
    fn verify_tls12_signature(
        &self,
        _: &[u8],
        _: &CertificateDer<'_>,
        _: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, rustls::Error> {
        Err(rustls::Error::General("MESH_TLS13_REQUIRED".into()))
    }
    fn verify_tls13_signature(
        &self,
        m: &[u8],
        c: &CertificateDer<'_>,
        d: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, rustls::Error> {
        firma(m, c, d)
    }
    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        vec![SignatureScheme::ED25519]
    }
}
