/// The public keys whose signature of `UPDATES` this app accepts (ADR-0090):
/// Ed25519, 32 bytes in Base64. The release signs with one of them; a second
/// one is listed while the key is being changed. Written by
/// `make update-keygen`, read by `tool/release/sign-updates.sh`, too.
const updateKeys = <String>['ORHGjWgVKq1PjUw6btD2wmhn1wkaZLAU2HjwZn3yrro='];
