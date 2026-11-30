use fonitas::{Client, Status, Tier};
use std::env;
use std::path::PathBuf;

fn lib_path() -> PathBuf {
    env::var_os("FONITAS_CORE_LIB")
        .map(PathBuf::from)
        .unwrap_or_else(|| {
            PathBuf::from(env!("CARGO_MANIFEST_DIR"))
                .join("../../fonitas-license-core/target/debug/libfonitas_core.dylib")
        })
}

#[test]
fn status_and_tier() {
    assert_eq!(Status::Expired.message(), "fonitas: lease expired");
    assert_eq!(Tier::from_code(99), Tier::None);
}

#[test]
fn client_fail_closed_without_a_lease() {
    let client = Client::open(lib_path()).expect("load libfonitas_core");
    assert!(!client.is_valid());
    assert!(!client.has_feature("ssh_sync"));
    assert_eq!(client.get_tier(), Tier::None);

    assert_eq!(client.init("", "").unwrap_err(), Status::InvalidArg);

    client
        .init("fonitas_sdk_rust_test", "")
        .expect("init");
    assert!(!client.is_valid());
    assert_eq!(client.get_tier(), Tier::None);
    assert!(!client.has_feature("pro_export"));
    assert_eq!(client.activate("").unwrap_err(), Status::InvalidArg);
    client.deactivate().expect("deactivate");
}
