# W09 production rollout

## Recorded baseline

E71 installed the three upload preparation SQL files on Executev2 and deployed
JWT-verified `guardedStorageUpload` revision 1. A signed synthetic fixture
wrote, read and removed both a direct Storage upload and a canonical upload.
Independent readback found zero fixture objects, pending dispatches and closed
admissions. The direct-writer cutover was absent, and legacy deletion v6 was
active. E70 rehearsed Stripe-linked deletion and Apple revocation in isolated
environments. See the [upload preparation record](../supabase/tests/account-deletion/README.md#canonical-upload-route-and-writer-cutover)
and [staged deletion runbook](../supabase/functions/deleteUserData-staged/README.md).

## Verify the deployed writers

Start with a read-only inventory from the release owner. For each supported
client, record its environment, serving host or distribution channel, app
version, build or deployment revision, reachable upload actions, and observed
Storage route. Mark artifacts that lack a deployment record as local evidence.

| Writer | Evidence and next check |
| --- | --- |
| Browser | The E72 local production build routes food photo and barcode uploads through `guardedStorageUpload`. The retained Developer Vite bundle calls the direct Storage SDK. The owner recalls browser prototypes and has no confirmed live origin. GitHub returned an empty deployments list and no accessible Pages record. If a deployment is found, identify its owner, hosting configuration and client activity before replacing or retiring it. Compare the served `UploadFile` implementation and exercise the candidate's photo and barcode actions with a synthetic account in the isolated environment. The `executelabs.ca` legal and support site is a separate repository. |
| Capacitor | The retained Developer app resource bundle calls the direct Storage SDK. Installed Capacitor apps receive their packaged web assets with a new app build. Inspect the history of the original Execute app in App Store Connect and TestFlight, and trace each still-supported build to its packaged bundle or an approved synthetic-device test. |
| Native Swift | The E71 Native Dev candidate configures the guarded Storage service. Keep its exact signed bundle and release backend paired in acceptance. Check whether any other build or feature uses Storage separately. |
| Managed Storage | On the exact hosted project, inventory direct upload requests, signed-upload issuance and redemption, resumable sessions and in-flight writes. Use read-only Storage settings and route-level aggregate logs where available. Record the coverage interval, then establish provider-backed expiry or explicit retirement of older capabilities and sessions. An empty canonical ledger covers only requests registered by the canonical path. |
| Privileged writers | Inventory job, Edge Function, integration and S3 writer owners against the actual project. Verify which uses of service or S3 access can write the `uploads` bucket. Move relevant writers onto coordinated admission or explicitly retire them. Record status and scope without exporting key values. |

E72 checked the original Execute Performance record in App Store Connect. Its
iOS 1.0 version is in Prepare for Submission. The separate TestFlight list
showed original bundle `com.executelabs.execute`, build 17, in internal
Testing. Apple recorded upload on August 28, before the canonical writer was
added to this migration. Builds 16 and 18 remained Ready to Submit. Keep
direct writes open for supported legacy clients until the team verifies their
replacement or retirement.

The 24-hour Executev2 API gateway count included both known E71 Storage
write fixtures. It returned zero other writes matching the direct uploads,
signed, resumable or S3 route prefixes. The sample establishes recent
observations only. It does not identify every deployed client, prove
capability expiry or cover unlogged privileged requests. The Edge Function
inventory showed only the guarded upload, legacy deletion, RevenueCat webhook
and AI invocation. The web Stripe functions in source were absent from this
project's deployed list.

The next deployable phase is the guarded browser and Capacitor client builds
while direct writes remain available. Rebuild and exercise both against an
isolated hosted project first, including upload error handling and owner
switching. Obtain separate release approval for the confirmed client channels.
Retain E71 preparation until supported old writers have migrated or have an
approved retirement plan, and the last admitted write is accounted for.

## Billing-linked owners

The E72 read-only subscription inventory found eight RevenueCat-linked stored
rows and zero Stripe-linked rows. All eight reported email customer IDs
and lacked a stored Auth UUID owner. Each email currently matches one Auth
record. That match alone gives no evidence of historic ownership or provider
authorization. [Aggregate inventory SQL](../supabase/tests/account-deletion/revenuecat-owner-inventory.sql)

A stored row is historical projection data and cannot establish active
subscription status. Keep RevenueCat projection rows out of the staged
Stripe-only rehearsal.

Native Premium currently combines server state with the RevenueCat SDK and
uses the owner's email as the RevenueCat customer ID. Before broad deletion,
prove that delayed renewal and transfer events cannot recreate the retired
owner and that a new Auth UUID reusing the email cannot inherit the old
customer's purchases implicitly. Preserve legitimate transfers to verified
active recipients. Require a verified owner-bound identity or explicit
reassociation and rehearse the active App Store, late webhook, same-email
registration, and unrelated subscriber cases in Sandbox. A RevenueCat customer
deletion cannot cancel a StoreKit subscription.
Follow the [subscriber deletion and UUID migration runbook](w09-revenuecat-subscriber-deletion.md)
for the rehearsal and rollout gates.

The native confirmation explains that Apple billing continues until canceled
and links directly to Apple's subscription management. The link is available
independently of the in-app account deletion confirmation.
[Apple account deletion guidance](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion)

## Sign in with Apple

An Apple-linked owner with an authenticated Execute session and no usable
Apple credential can complete account deletion and receive manual Apple
revocation instructions. Detect that case from the verified Auth identity and
a healthy credential lookup. Retain the generic instructions locally through
relaunch until dismissed, with no account identifier. Provider errors and
unreadable custody records cannot serve as revocation evidence.
[Apple token revocation guidance](https://developer.apple.com/documentation/technotes/tn3194-handling-account-deletions-and-revoking-tokens-for-sign-in-with-apple)

Keep automatic custody gated until a signed hosted callback proves that the
refresh grant arrives, and an Apple-only owner can resume partial deletion
after their Execute session expires. Reconcile a newly issued grant through
that retry and verify which provider authorization the receipt covers.

## Cutover and recovery

1. Capture the production preparation catalog and exact endpoint revisions.
   Rehearse the fourth upload SQL file on an isolated clone. Verify successful
   canonical writes and ordinary reads, rejection of direct writes, and absence
   of orphaned test bytes. Include a synthetic witness account. Obtain separate
   production cutover approval after the writer inventory and drain are verified.
2. Keep production deletion behind its gate until entity ownership, checkout
   drain, billing identity and Apple grant handling are verified together.
   Include the existing v6 route in compatibility and retirement planning. Old
   web and Capacitor clients still call that route, and replacing it requires a
   separately verified recovery plan. The preserved v6 source establishes the legacy baseline. See the December 4
   hosted rehearsal and preflight below. Keep v6 in place while rehearsing the
   new endpoint. Test deletion only with an approved disposable account and
   independent readback.
3. To restore E71 upload preparation, disable deletion, independently confirm
   the route is unavailable and admitted work is terminal, and reconcile
   dispatches. Apply [`reverse-storage-upload-writer-cutover.sql`](../supabase/tests/account-deletion/reverse-storage-upload-writer-cutover.sql)
   against the exact catalog. It removes only the cutover RPC and two restrictive
   direct-writer policies. Verify that both write paths work and compare the
   restored catalog to the preparation snapshot. Review any surviving billing
   or deletion state separately. This reversal changes write admission and
   preserves the canonical route.

The E72 isolated PostgreSQL rehearsal restored the preparation catalog and
confirmed both write paths at the SQL boundary. The cutover rollback refused a
changed policy, a pending dispatch, and an active upload closure. The fixture
uses synthetic Auth and Storage schemas. Hosted Storage byte and endpoint
verification remain part of the next isolated rollout rehearsal.

## Restore the E71 catalog after a deletion rollout

Capture the E71 preparation catalog and endpoint revisions before changes.
Withdraw the new deletion, Checkout and Apple-grant capture routes and wait for
admitted work to reach verified outcomes. Preserve any active billing or Apple
records for reconciliation. If enabled, reverse
[Stripe Checkout admission](../supabase/tests/account-deletion/reverse-stripe-checkout-admission.sql),
[Apple grant custody](../supabase/tests/account-deletion/reverse-apple-grant-custody.sql)
and the [billing projection fence](../supabase/tests/account-deletion/reverse-billing-projection-fence.sql).
Reverse the writer cutover and confirm the direct and canonical upload paths
are available. Schedule a brief window without new canonical dispatches for the
remaining schema reversal.

Apply the [scoped deletion guard reversal](../supabase/tests/account-deletion/reverse-deletion-guards-to-upload-preparation.sql)
when Stripe retirement markers, upload closures and pending upload dispatches
have been reconciled. It removes the four entity and Stripe retirement guards
while retaining the three E71 upload preparation files. A nonempty ledger or
unexpected database dependency stops the transaction. Keep closed identities
and retirement markers in place if a provider event can still recreate a
retired projection. Obtain an approved reconciliation plan in that case.

Compare the resulting catalog and endpoint revisions to the captured baseline.
Verify both upload routes and ordinary entity and billing writes with approved
synthetic fixtures. The [local rollback fixture](../supabase/tests/account-deletion/test_staged_schema_reversal.py)
compares the schema before and after both supported reversal sequences. Any
prior data changes require their own recovery assessment.

## Build 19 and production handoff

The replacement is Execute Performance 1.0 build 19, the original
`com.executelabs.execute` bundle on the original App Store Connect record.
Its signed TestFlight Internal Only export targets Executev2. Food photo
and barcode both use the packaged `guardedStorageUpload` route. The
matching Release build launched on the QA simulator. The signed export has
SHA-256 `b1675242803c87dee4645089506d7b475e8fefa6f31a68d023a5d57cebe123d0`.
Build 17 still had three sessions in the last seven days. The existing LSD
internal group has three testers and automatic distribution for Xcode builds.

| Step | Evidence required before proceeding |
| --- | --- |
| Internal distribution | Owner approves delivery to the original app record and the LSD group. Verify processing, the 1.0 (19) identifier, internal-only access, and group assignment. |
| Tester adoption | Confirm the three testers have a guarded replacement. Exercise both entry points on installed build 19 using a disposable account. Capture the guarded route, exact object readback, and owner change/error behavior. The simulator and source evidence do not cover the physical camera. |
| Writer inventory and drain | Recheck deployed web and Capacitor origins. Record the last direct or signed write, signed capability expiry, resumable sessions, unfinished dispatches, and privileged writers. Reconcile every unknown dispatch using independent evidence. |
| W09 cutover | Capture the live catalog and function revisions again. Confirm the writer drain and rehearse rollback against the captured schema. Seek approval for the fourth upload SQL file and any legacy build retirement after tester adoption. |
| W09 deletion | Keep production deletion separate from writer cutover. Verify production billing ownership and Apple custody for the rollout population, including retry safety. Require receipt version 1 from the signed native client and verify terminal outcomes before increasing scope. |

The current read-only baseline is in
[`production-rollout-readback.sql`](../supabase/tests/account-deletion/production-rollout-readback.sql).
At this checkpoint Executev2 had guarded upload revision 1, legacy deletion
revision 6 and RevenueCat webhook revision 8. The writer-cutover RPC and both
restrictive direct-write policies were absent. Build 17 distribution continues
during migration.

To roll back a client delivery, stop assigning build 19 and retain the
supported build and current Storage admission. For a later database cutover,
use the existing writer-cutover reversal after verifying that in-flight work
is terminal. Keep retirement markers while late billing events can arrive.

## 2026-12-03 — Legacy deletion source rollback

Supabase Support (SU-557512, December 2) confirmed that the Management API
returns uncompressed ESZIP and that retrieving the stored compiled v6 bundle
is unsupported. Source redeployment is the supported rollback approach.

The unchanged three-file closure matched the E17 Dashboard capture and evidence
ZIP, E41 source ZIP, and E52 CLI download tied to active revision 6 with legacy
gateway JWT verification enabled. The provider digest is historical metadata.
The source package, SHA256 manifest, evidence and operator commands are in the
migration delivery `Executev2-deleteUserData-v6-source-rollback.zip`.
Six offline mock assertions passed. Strict Deno 2.8.1 checking reported three
legacy type errors. The original hosted runtime and resolved SDK are unknown.
The recorded E67 hosted rollback withdrew staged routes and restored its
isolated schema. Exact-package hosted bundling, redeployment and behavior remain
pending. Keep production deletion gated and never invoke the legacy production
route as a probe. Separate authorization is required for rollout. Code
restoration cannot recover deleted accounts, rows, files or canceled
subscriptions. W09, W15 and the release gates retain their existing status.

## 2026-12-04 — Production preflight and rollout hold

The exact historical v6 source passed hosted deployment and JWT verification
on the Free rehearsal project. The download matched all three source hashes.
The synthetic target lost two goals, and the witness, both Auth identities
and both Storage objects survived. The temporary route and data were removed.

Fresh Executev2 dashboard and SELECT readbacks show the v6 baseline listed,
guarded upload deployment count 1, exact dispatch installed, zero pending
dispatches or closed admissions, and neither canonical-only policy nor the
guarded closure RPC. The production billing fence, verified billing read,
Checkout admission, and Apple custody prerequisites are absent. Eight legacy
RevenueCat-linked rows remain unverified. No production write was performed.

The W09 production preflight delivery pins the cutover and reversal SQL by
SHA-256. Eight fresh local PostgreSQL groups and seven guarded/staged Deno
tests passed. Hold the upload cutover pending verified writer replacement
and drain, including legacy TestFlight, web, privileged, signed and resumable
writers. Treat production deletion as a later decision. The guarded release
slug still needs an entrypoint and hosted readiness wiring. Approval for
the upload change does not authorize deployments or deletion enablement.

### Legacy client retirement and conditional approval

The owner confirmed that prior legacy iterations have no users and are
retired. The upload-only policy/RPC cutover and scoped reversal are approved
once current Storage drain and privileged-writer checks pass. Retain the
legacy artifacts for evidence. No application or data removal is required
for this approved policy change.

Current tracked client upload code routes through guardedStorageUpload.
The source inventory does not cover external jobs with service or S3 access.
Supabase documents a two-hour signed-upload lifetime and a 24-hour ordinary
resumable session lifetime, and permits an already verified final request to
finish after expiry. Establish last issuance or activity from available logs
and account for in-flight work independently. Existing signed URLs can survive
RLS changes. Use the [Supabase Storage upload FAQ](https://supabase.com/docs/guides/storage/uploads/faq).

The production Logs Explorer opened, but the browser session did not expose
readable controls or results for the fresh window. Existing SELECT readback
and the historical gateway window cannot fill that gap. Keep cutover pending
until the conditional approval criteria are verified.

### Upload cutover complete and account deletion preparation

Executev2 now has the two canonical-only upload policies and the service-only
closure RPC. A disposable production owner verified guarded uploads and the
direct-write denial, then was removed with its exact test files. See [Progress
Log row 244](https://docs.google.com/spreadsheets/d/1_OzvTKdgPQoWczXRffeqoZuHOj5Nh2tlQ1xYuJYecLY/edit#gid=1001&range=A244:G244).

Fresh read-only production evidence confirmed the deletion foundation, verified
billing contracts, Checkout admission and Apple custody are absent. Eight
unverified legacy RevenueCat projections remain. The dedicated December 4
deletion cutover package contains the production catalog snapshot, atomic
foundation SQL and scoped reversal. PostgreSQL 17 verified exact restoration
with guarded uploads still active and direct uploads still blocked. Seventeen
guarded, staged and Apple tests passed locally. No hosted change was made.

The first approval covers only the four database safeguards and their scoped
reversal. Keep the deletion client gated through this step. The release route
still needs an entrypoint and hosted readiness verification. The existing
App Store deletion verifier only admits Sandbox records. Production paid
ownership, Apple custody and the signed canary require separate evidence
before broader activation.

### Missing entity ownership prerequisite on Executev2

The December 4 pre-apply catalog comparison matched all 532 entries. A check
against the exact SQL found that production lacked all 19 restrictive entity
ownership policies required before installing the live-Auth policies. The
original local rehearsal had installed the prerequisite through all migrations.
Production was held before any write or fixture creation. Aggregate inspection
found eight UUID-less rows with consistent, current Auth email matches, zero
conflicting claims and zero orphaned UUIDs. Legacy RevenueCat ownership remains
unverified.

The rollout packet's ownership-policy addendum contains the revised atomic
install and matching reversal. A fresh local rehearsal without the prerequisite
proved the original transaction refused the baseline, then verified the expanded
install and exact rollback with guarded upload admission still enabled. Adding
the policies changes production data access and requires approval of the
expanded scope.

### Expanded database safeguards applied and verified

The expanded, hash-verified package was applied to Executev2 on December 4
after the production catalog matched the 532-entry baseline. All prior
catalog definitions remained identical. Readback confirmed the 19 additional
ownership policies and corresponding live-Auth policies, binding triggers,
UUID constraints and service-role retirement RPC. The eight unverified
RevenueCat projections were unchanged in aggregate.

A disposable signed-in owner wrote and read a normal goal and a legacy
email-attributed goal that was bound to the Auth UUID. The guarded upload
returned HTTP 201 and independent Storage readback matched the bytes.
Direct upload returned HTTP 400 with an RLS rejection, and origin readback
confirmed no object. Both goals, the exact test files and the temporary Auth
account were removed and their absence verified. No rollback was needed.

All deployed Edge Function revisions remained unchanged. Guarded upload is
active and the new guarded deletion route is still gated. Proceed with
isolated entrypoint, billing and Apple custody qualification before requesting
approval for a signed production deletion canary. See [Progress Log row
247](https://docs.google.com/spreadsheets/d/1_OzvTKdgPQoWczXRffeqoZuHOj5Nh2tlQ1xYuJYecLY/edit#gid=1001&range=A247:G247).

### Versioned SQL and isolated endpoint candidate

The exact applied [foundation SQL](../supabase/tests/account-deletion/install-deletion-foundation-with-ownership-policies.sql)
and its [scoped reversal](../supabase/tests/account-deletion/reverse-deletion-foundation-with-ownership-policies.sql)
are versioned alongside the test fixtures. The applied SQL is outside the
automatic migration chain. Its SHA-256 is
`27dbfd6b9205dd5914e7425cc3500c8e7f5304f9daf919cb5280568781aecb28`.
The reversal SHA-256 is
`57ed8c30d85f71afb87b9078551122841a170cb634b7e0bed4d663a22c61e21a`.

The `deleteUserData-guarded` candidate now has a JWT-verified entrypoint and
an isolated, service-only readiness SQL file. It only admits an explicitly
configured synthetic email and Auth UUID. Type-checking and the handler tests
passed. The synthetic account lifecycle still needs an isolated end-to-end
run. Production remained gated and provider-linked owners are outside this
candidate.
