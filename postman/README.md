# Postman collection

Files:
- `HomeLedger.postman_collection.json`: every endpoint in `shared/openapi.yaml`, grouped as Health, Auth, Me and "Should fail" negative checks. Each request has a description and tests.
- `HomeLedger.local.postman_environment.json`: variables for the local API (`http://localhost:3000`).

`shared/openapi.yaml` is the source of truth. This collection is updated in the same change whenever an endpoint is added or changed (see `CLAUDE.md`).

## Import

1. Open Postman and choose **Import**, then drop both JSON files in.
2. Pick **Home Ledger - Local** in the environment dropdown (top right).
3. Set `email` in the environment to an inbox you can open.

## Sign in

1. Start the API: `cd backend` then `npm run dev`.
2. Run **Health / Readiness**. It should return 200 `ok` (the database is reachable).
3. Run **Auth / 1. Request OTP**. A 6-digit code is emailed to `email`.
4. Put the code into the environment variable `otpCode`, then run **Auth / 2. Verify OTP**.
   `accessToken`, `refreshToken` and `profileId` are saved automatically.
5. Protected requests (Me, Sessions, Logout) now work. Access tokens expire after 15 minutes: run **Auth / 3. Refresh tokens** when you get 401.

A `deviceId` is generated once for your Postman install. To test a second device (for **Revoke a session**), clear `deviceId`, sign in again, then run **List sessions**.

## Run everything at once

Collection runner: right-click the collection, choose **Run**. Run **Request OTP** and **Verify OTP** by hand first, since the code comes by email. Avoid looping "Verify with a wrong code": repeated failures lock the account temporarily.

## Secrets

Tokens and codes are stored as **secret** environment values in your Postman only. Don't export the environment with values filled in, and don't commit it back with tokens. The committed file has them empty.
