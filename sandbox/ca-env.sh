# Sourced by build steps that download. If a corporate CA was passed as a
# build secret, trust it for that step only; it is never written to a layer.
CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
if [ -s /run/secrets/corp_ca ]; then
  cat "$CA_BUNDLE" /run/secrets/corp_ca > /tmp/ca-bundle.pem
  CA_BUNDLE=/tmp/ca-bundle.pem
fi
export SSL_CERT_FILE="$CA_BUNDLE" CURL_CA_BUNDLE="$CA_BUNDLE" PIP_CERT="$CA_BUNDLE" REQUESTS_CA_BUNDLE="$CA_BUNDLE"