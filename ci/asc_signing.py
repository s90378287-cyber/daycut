#!/usr/bin/env python3
"""TestFlight 업로드 대체 서명 (CI 전용, .github/workflows/testflight.yml).

Xcode 자동 서명(클라우드 서명)이 서명 없는 아카이브의 내보내기를 거절할 때만 쓴다.
App Store Connect API 로 임시 배포 인증서(IOS_DISTRIBUTION)와 번들 ID 마다 App Store 프로파일(IOS_APP_STORE)을
만들고, 업로드가 끝나면 모두 지운다. App Store · TestFlight 에 이미 올라간 빌드는 Apple 이 다시 서명하므로
인증서를 지워도 영향이 없다.

  create  --out DIR --bundle-id ID [--bundle-id ID ...] [--app-group GROUP]
          인증서 · 키 · p12 · 프로파일(번들 ID 마다)을 DIR 에 만들고 state.json 에 ID 를 적는다.
          App ID 가 없으면 만든다(위젯 확장 com.hanwool.daycut.widget 등). --app-group 이 있으면
          App ID 마다 App Groups 기능을 켜고, 만든 프로파일에 그 그룹이 들어 있는지 확인한다.
          App Group 자체(group.com.hanwool.daycut)를 만들거나 App ID 에 연결하는 것은 App Store Connect API 에 없다
          → 프로파일에 그룹이 없으면 개발자 포털에서 한 번 등록하라고 안내하고 멈춘다(종료 코드 3).
          --healthkit-for ID 가 있으면 그 App ID 에 HealthKit 기능(HEALTHKIT)을 켜고, 그 프로파일에
          com.apple.developer.healthkit 이 들어 있는지 확인한다 (없으면 포털 안내 · 종료 코드 3).
  cleanup --out DIR   state.json 의 프로파일 · 인증서를 지운다 (없으면 아무것도 안 함). App ID 는 지우지 않는다.

API 키는 환경 변수로만 받는다: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH(.p8 경로).
p12 비밀번호는 환경 변수 P12_PASSWORD. 비밀 값은 출력하지 않는다.
필요 패키지: cryptography
"""

import argparse
import base64
import json
import os
import plistlib
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, rsa
from cryptography.hazmat.primitives.asymmetric.utils import decode_dss_signature
from cryptography.hazmat.primitives.serialization import pkcs12
from cryptography.x509.oid import NameOID

API = "https://api.appstoreconnect.apple.com/v1"


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def token() -> str:
    key_id = os.environ["ASC_KEY_ID"]
    issuer = os.environ["ASC_ISSUER_ID"]
    with open(os.environ["ASC_KEY_PATH"], "rb") as f:
        key = serialization.load_pem_private_key(f.read(), password=None)
    now = int(time.time())
    header = b64url(json.dumps({"alg": "ES256", "kid": key_id, "typ": "JWT"}).encode())
    payload = b64url(json.dumps({"iss": issuer, "iat": now, "exp": now + 15 * 60, "aud": "appstoreconnect-v1"}).encode())
    signing_input = f"{header}.{payload}".encode()
    der = key.sign(signing_input, ec.ECDSA(hashes.SHA256()))
    r, s = decode_dss_signature(der)
    return f"{header}.{payload}.{b64url(r.to_bytes(32, 'big') + s.to_bytes(32, 'big'))}"


def call(method: str, path: str, body=None):
    request = urllib.request.Request(
        API + path,
        method=method,
        data=json.dumps(body).encode() if body is not None else None,
        headers={"Authorization": f"Bearer {token()}", "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            raw = response.read()
            return response.status, json.loads(raw) if raw else {}
    except urllib.error.HTTPError as error:
        raw = error.read()
        try:
            return error.code, json.loads(raw)
        except ValueError:
            return error.code, {"errors": [{"detail": raw.decode(errors="replace")[:500]}]}


def describe(result) -> str:
    return "; ".join(
        f"{e.get('code', '')}: {e.get('title', '')} {e.get('detail', '')}".strip()
        for e in result.get("errors", [])
    ) or json.dumps(result)[:500]


def save_state(out: str, state: dict) -> None:
    with open(os.path.join(out, "state.json"), "w") as f:
        json.dump(state, f)


def find_or_create_bundle_id(identifier: str, name: str) -> str:
    """App ID(번들 ID 리소스)를 찾고, 없으면 만든다. 리소스 id 를 돌려준다."""
    status, result = call("GET", "/bundleIds?" + urllib.parse.urlencode({
        "filter[identifier]": identifier, "limit": "200",
    }))
    if status != 200:
        sys.exit(f"bundleIds 조회 실패 ({status}): {describe(result)}")
    matches = [b for b in result.get("data", []) if b["attributes"]["identifier"] == identifier]
    if matches:
        print(f"App ID {identifier}: {matches[0]['id']}")
        return matches[0]["id"]
    status, result = call("POST", "/bundleIds", {"data": {
        "type": "bundleIds",
        "attributes": {"identifier": identifier, "name": name, "platform": "IOS"},
    }})
    if status != 201:
        sys.exit(f"App ID {identifier} 를 만들지 못했어요 ({status}): {describe(result)}")
    print(f"App ID {identifier} created: {result['data']['id']}")
    return result["data"]["id"]


def ensure_capability(bundle_id: str, identifier: str, capability: str) -> None:
    """App ID 에 기능(APP_GROUPS · HEALTHKIT …)을 켠다 (이미 켜져 있으면 그대로)."""
    status, result = call("GET", f"/bundleIds/{bundle_id}/bundleIdCapabilities?limit=200")
    if status != 200:
        sys.exit(f"{identifier} 기능 조회 실패 ({status}): {describe(result)}")
    if any(c["attributes"].get("capabilityType") == capability for c in result.get("data", [])):
        print(f"{identifier}: {capability} already enabled")
        return
    status, result = call("POST", "/bundleIdCapabilities", {"data": {
        "type": "bundleIdCapabilities",
        "attributes": {"capabilityType": capability},
        "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle_id}}},
    }})
    if status not in (200, 201):
        sys.exit(f"{identifier} 에 {capability} 기능을 켜지 못했어요 ({status}): {describe(result)}")
    print(f"{identifier}: {capability} enabled")


def profile_entitlements(profile_content: bytes) -> dict:
    """서명된 프로파일(CMS) 안의 plist 에서 Entitlements 를 읽는다."""
    start = profile_content.find(b"<?xml")
    end = profile_content.find(b"</plist>")
    if start < 0 or end < 0:
        return {}
    try:
        return plistlib.loads(profile_content[start:end + len(b"</plist>")]).get("Entitlements", {})
    except Exception:  # noqa: BLE001 - 읽지 못하면 확인을 건너뛴다
        return {}


def create(out: str, bundle_identifiers: list, name: str, app_group: str, healthkit_for: list) -> None:
    os.makedirs(out, exist_ok=True)
    state: dict = {"profiles": []}
    save_state(out, state)

    # 1) 번들 ID 리소스 (없으면 만든다) + App Groups 기능
    bundle_ids = {}
    for identifier in bundle_identifiers:
        label = "DAYCUT Widget" if identifier.endswith(".widget") else "DAYCUT"
        bundle_ids[identifier] = find_or_create_bundle_id(identifier, label)
        if app_group:
            ensure_capability(bundle_ids[identifier], identifier, "APP_GROUPS")
        if identifier in healthkit_for:
            ensure_capability(bundle_ids[identifier], identifier, "HEALTHKIT")

    # 2) 키 · CSR → 배포 인증서
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    csr = (
        x509.CertificateSigningRequestBuilder()
        .subject_name(x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, name)]))
        .sign(private_key, hashes.SHA256())
    )
    csr_pem = csr.public_bytes(serialization.Encoding.PEM).decode()
    certificate = None
    for certificate_type in ("IOS_DISTRIBUTION", "DISTRIBUTION"):
        status, result = call("POST", "/certificates", {"data": {
            "type": "certificates",
            "attributes": {"certificateType": certificate_type, "csrContent": csr_pem},
        }})
        if status == 201:
            certificate = result["data"]
            print(f"certificate created: {certificate_type} {certificate['id']}")
            break
        print(f"certificate {certificate_type} 실패 ({status}): {describe(result)}")
    if certificate is None:
        sys.exit("배포 인증서를 만들지 못했어요 (팀의 배포 인증서 개수 한도일 수 있어요: Certificates 에서 안 쓰는 것을 정리)")
    state["certificate_id"] = certificate["id"]
    save_state(out, state)

    cert = x509.load_der_x509_certificate(base64.b64decode(certificate["attributes"]["certificateContent"]))
    # ExportOptions 의 signingCertificate 에 SHA-1 을 넣어 이 인증서만 정확히 고르게 한다
    state["certificate_sha1"] = cert.fingerprint(hashes.SHA1()).hex().upper()
    save_state(out, state)
    p12 = pkcs12.serialize_key_and_certificates(
        name.encode(), private_key, cert, None,
        # macOS security import 가 읽는 예전 방식(3DES · SHA1)으로 묶는다
        serialization.PrivateFormat.PKCS12.encryption_builder()
        .kdf_rounds(50000)
        .key_cert_algorithm(pkcs12.PBES.PBESv1SHA1And3KeyTripleDESCBC)
        .hmac_hash(hashes.SHA1())
        .build(os.environ["P12_PASSWORD"].encode()),
    )
    with open(os.path.join(out, "distribution.p12"), "wb") as f:
        f.write(p12)
    os.chmod(os.path.join(out, "distribution.p12"), 0o600)

    # 3) 번들 ID 마다 App Store 프로파일
    missing_group = []
    missing_healthkit = []
    for identifier, bundle_id in bundle_ids.items():
        suffix = "widget" if identifier.endswith(".widget") else "app"
        status, result = call("POST", "/profiles", {"data": {
            "type": "profiles",
            "attributes": {"name": f"{name} {suffix}", "profileType": "IOS_APP_STORE"},
            "relationships": {
                "bundleId": {"data": {"type": "bundleIds", "id": bundle_id}},
                "certificates": {"data": [{"type": "certificates", "id": certificate["id"]}]},
            },
        }})
        if status != 201:
            sys.exit(f"{identifier} 프로파일을 만들지 못했어요 ({status}): {describe(result)}")
        profile = result["data"]
        content = base64.b64decode(profile["attributes"]["profileContent"])
        file_name = f"profile-{suffix}.mobileprovision"
        with open(os.path.join(out, file_name), "wb") as f:
            f.write(content)
        state["profiles"].append({
            "bundle_identifier": identifier,
            "profile_id": profile["id"],
            "profile_name": profile["attributes"]["name"],
            "profile_uuid": profile["attributes"].get("uuid", ""),
            "file": file_name,
        })
        save_state(out, state)
        print(f"profile created: {profile['id']} ({profile['attributes']['name']}) for {identifier}")
        entitlements = profile_entitlements(content)
        if app_group:
            groups = entitlements.get("com.apple.security.application-groups", [])
            if app_group not in groups:
                missing_group.append(identifier)
        if identifier in healthkit_for and not entitlements.get("com.apple.developer.healthkit"):
            missing_healthkit.append(identifier)

    if missing_healthkit:
        print(f"::error::프로파일에 HealthKit 이 없어요: {', '.join(missing_healthkit)}")
        print("개발자 포털 → Identifiers → App IDs → 위 App ID → HealthKit 체크 → Save 한 뒤 다시 실행해 주세요.")
    if missing_group:
        print(f"::error::프로파일에 App Group {app_group} 이 없어요: {', '.join(missing_group)}")
        print("App Store Connect API 로는 App Group 을 만들거나 App ID 에 연결할 수 없어요. 개발자 포털에서 한 번만 해 주세요:")
        print(f"  1) Certificates, Identifiers & Profiles → Identifiers → App Groups → + → {app_group} 등록")
        print(f"  2) Identifiers → App IDs → {', '.join(bundle_identifiers)} 각각 App Groups 체크 → Configure → {app_group} 선택 → Save")
    if missing_group or missing_healthkit:
        sys.exit(3)


def cleanup(out: str) -> None:
    path = os.path.join(out, "state.json")
    if not os.path.exists(path):
        print("nothing to clean up")
        return
    with open(path) as f:
        state = json.load(f)
    failed = False
    targets = [("profiles", p["profile_id"]) for p in state.get("profiles", []) if p.get("profile_id")]
    if state.get("profile_id"):  # 예전 state.json (프로파일 1개)
        targets.append(("profiles", state["profile_id"]))
    if state.get("certificate_id"):
        targets.append(("certificates", state["certificate_id"]))
    for kind, resource_id in targets:
        status, result = call("DELETE", f"/{kind}/{resource_id}")
        if status in (200, 204, 404):
            print(f"deleted {kind} {resource_id}")
        else:
            failed = True
            print(f"::warning::{kind} {resource_id} 를 지우지 못했어요 ({status}): {describe(result)}")
    if failed:
        sys.exit(1)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=["create", "cleanup"])
    parser.add_argument("--out", required=True)
    parser.add_argument("--bundle-id", action="append", dest="bundle_ids",
                        help="여러 번 줄 수 있다 (앱 · 위젯 확장). 없으면 com.hanwool.daycut")
    parser.add_argument("--app-group", default="", help="예: group.com.hanwool.daycut")
    parser.add_argument("--healthkit-for", action="append", default=[],
                        help="HealthKit 기능을 켤 번들 ID (앱만, 여러 번 줄 수 있다)")
    parser.add_argument("--name", default="DAYCUT CI")
    args = parser.parse_args()
    if args.command == "create":
        create(args.out, args.bundle_ids or ["com.hanwool.daycut"], args.name, args.app_group, args.healthkit_for)
    else:
        cleanup(args.out)


if __name__ == "__main__":
    main()
