# Atajos del proyecto. Cada receta es un comando de Flutter o Dart, para que
# la CI y la verificación local ejecuten exactamente lo mismo.

setup:
    flutter pub get
    dart run build_runner build --delete-conflicting-outputs

run:
    flutter run

test:
    flutter test

guardianes:
    dart run tool/guardianes/todos.dart

# NB Mesh nativo: formato, lints y pruebas, incluida la interoperabilidad con
# el nodo de NB Hub del PC (necesita el repositorio de NB Hub al lado).
native:
    cd native && cargo fmt --check && cargo clippy --locked --all-targets -- -D warnings && cargo test --locked

# Las bibliotecas nativas de los tres ABI de Android.
mesh:
    dart run tool/mesh_nativo.dart

verify: setup native
    dart format --output=none --set-exit-if-changed lib test tool
    flutter analyze
    flutter test
    dart run tool/guardianes/todos.dart

apk: mesh
    flutter build apk --release --split-per-abi
    flutter build apk --release
