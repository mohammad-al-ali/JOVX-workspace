# OpenAPI contract

`openapi.json` is the API contract (ADR 0003). The Dart client in `../../../jovx_api_client` is generated from it.

It is **not hand-edited**. It is produced from the controllers and checked by `OpenApiContractTest`
(no database needed), so a stale file fails `mvn test`.

## After you change an endpoint or DTO

```powershell
.\mvnw.cmd test "-Dtest=OpenApiContractTest" "-Dopenapi.write=true"   # rewrites docs/openapi/openapi.json
git diff docs/openapi/openapi.json                                    # review the contract change
cd ..\jovx_api_client; dart run swagger_parser; dart run build_runner build --delete-conflicting-outputs
```

Then run `flutter analyze` in both apps; a breaking contract change shows up as compile errors there.

## Running the live document

Set `OPENAPI_ENABLED=true` and open `GET /v3/api-docs`. It is off by default, so production does not publish it.
