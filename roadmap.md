# Roadmap

- [x] SuperAdmin can delete a client from Client administration (reason required, logged; refused while live projects or logins exist).

- [x] Concept mockup screenshots show as tiles; clicking a tile opens the full image in a popup with Download/Remove. Verified on desktop and phone width.

- [x] Rich text boxes keep a fixed height and scroll; each field takes up to 3,000 words with a live count. Verified: 3,000 words saved, 3,001 refused, box height unchanged; 14 focused tests pass.

- [x] Rich text in every Concept and Proposal field: formatting kept on paste (headings, lists, tables, links, emphasis), images pasted/dropped/inserted as private hash-checked stage files; earlier plain notes still display. Verified on the labelled Sample Challenges Verification project (paste, image insert, save, reload, re-edit, phone); 12 focused tests pass. Text colours and fonts from pasted content are not kept.

- [x] Concept documentation: add a separately saved Challenges & Issues field; saving and reopening verified.
- [x] Concept mockups: dedicated multiple-screenshot upload and private hash-verified image previews, retaining existing attachments and permissions. Two screenshots uploaded and reopened, download and removal verified; seven focused tests pass. Labelled Sample Challenges Verification project retained because deletion requires a SuperAdmin.

- [x] Project classifications: new/edit project forms select one or more of the five requested options; saved choices show on project rows and engagement headings. Temporary Management login created a labelled test project, saved/reopened multiple choices and verified phone layout; 11 focused tests passed.
- [x] Client classifications: Clients, Civil partners, Academic partners, Others, None in client creation/editing and visible on Projects, client details and Client administration. Temporary Management login created a labelled test client, changed Civil partners to Academic partners and verified reload and phone display; all 19 focused tests passed. Existing permissions retained.

- [x] Repeated sign-in handoff: public sign-in loader now rechecks the session when the root auth event invalidates the router, instead of only checking on mount; root refresh waits until the auth session lock is released. Signed-in home links show Open portal. Browser verified real-session arrival redirects the already-open sign-in page to Dashboard, direct signed-in /auth redirects, and home entry opens Dashboard without another login. Full Google-provider round trip was not performed.

- [x] Default engagement lead (0074–0075, 6 Dec 2026): hafidz@fridayanalytics.org is the protected default for new engagements; assigned through the guarded function to all three previously unassigned engagements, leaving the Sample project's existing lead row unchanged. Signed-in new Sample Default Lead Verification creation automatically assigned Hafidz; Team-page reload and all three existing assignments verified. Default changes and memberships are audited; active operational-role eligibility is checked at assignment time. No evidence or gates changed.

- [x] Management engagement sections and lead assignment (0068–0070, 6 Dec 2026): active Management can enter/revise every engagement-cycle detail section, including versioned planning registers, scope/design/targets, collection requirements/draft parameters, cycle/case links, evidence/load details, report drafts and close-out; dedicated Team-tab control assigns an eligible FA engagement lead on any client project through a guarded database function with the existing append-only event log. Analyst decisions, gate signatures, research start/stop, output QA/sharing/withdrawal/release, direct team administration, updates/deletes and amendment approvals retain their existing role checks. Real Management login created the labelled Sample Management Section Check project and saved/read back its draft brief; all section controls and lead-assignment empty state checked. 121 unit tests, typecheck, build and read-only SQL regression checks passed.
- [x] First actual engagement-lead assignment (0071, 6 Dec 2026): FA Management may now sit alongside an operational FA Staff role, so hafidz@fridayanalytics.org was granted investigator access from the Team screen and assigned engagement lead on the Sample project through the guarded function; it reads back in the Team tab. Management-only accounts stay ineligible.
- [x] Admin and engagement-lead detail editing verified end to end (0072–0073, 6 Dec 2026): SuperAdmin, active FA Management and the project's engagement lead can revise recorded screening details (item score, matched terms, source line, chunk, note) and case-link notes; scoped policies plus the corrected item/case guards permit only those fields, while original void rules and all append-only evidence, custody, gate, approval, QA and release safeguards remain. Engagement screens now recognise every global role held by dual-role accounts without changing the database's gate rules. Sample Management Section Check has clearly labelled Sample prerequisites and G0/G1/G2 signatures (G2 design v1); as hafidz, the browser opened baseline cycle 0, linked CASE-2026-014, added existing test item CMT-0002, saved score 7.5 / terms sample, verified / source line Sample source line 42 / chunk 3 / item note and the case note, then confirmed every exact value after reload and by database read-back. 121 unit tests, new SQL guard checks and build passed; no evidence original, file, hash or custody record changed.

- [x] Client administration (0061): left menu for SuperAdmin/Management, all clients and existing membership plans/seats, SuperAdmin-only client-detail/database-reference edits with immutable audit. Signed-in save/reopen/restoration passed; 8 focused tests passed, build OK. Database references do not provision or migrate schemas or connect to outside hosts; size/health remain unmeasured.

- [x] Client tiles show database name, size and health beside the client name; honest unconfigured/unmeasured states are shown because client database assignments and telemetry are not yet implemented. No database or evidence changes.

- [x] 2026-11-14 — Database arrangement confirmed: each client will have its own schema in the current Cloud Vault PostgreSQL database; DarkNight is exclusively FridayAnalytics; evidence and report files remain at home. Decision recorded only; no schema/data/file changes performed.
- [ ] Implement separate client schemas in Cloud Vault — requires a scoped migration plan preserving existing permissions, shared configuration and evidence/custody references; not implemented by the arrangement confirmation.

- [x] 2026-11-14 — Project details: shared edit action on Projects and engagement header for users authorised by existing can_manage_project; name, summary and due date only, preserving client/code identity, signed briefs, gates and RLS.

- [x] SuperAdmin housekeeping (0057): SuperAdmin-only, reasoned project/capture-job deletion via append-only tombstones plus User activity; RLS hides removed records, original rows/evidence/custody retained; running jobs refused and worker excludes deleted jobs. Signed-in failed test-job deletion, direct-URL hiding and activity read-back passed; project confirmation keyboard/phone checked without deleting existing project. 111 unit tests passed; SQL Part A passed, Part B B1–B10 saved/unrun (privileged rollback fixtures needed). Docs: docs/housekeeping.md.

- [x] Scope reduced to identity/navigation and home vault; hide project navigation and case Projects button without deleting existing work
- [x] Stage 1 implementation: 0009/0010 plus 0011 identity/invite boundaries and 0012 staff-policy helper; single sign-in, client types, management read access, recorded invites, client portal shell and themes. Authenticated browser checks passed for acceptance, used-token refusal, staff-route isolation, enable guard, second invite/cap, deactivate/reactivate/cancel/resend; 18 unit tests pass and preview build is clean.
- [ ] Stage 1 SQL suite execution: tests/sql/portal_foundation_test.sql saved; blocked by absence of a privileged test connection (managed shell cannot execute functions or update rows). No database privileges widened.
- [ ] Production auth Site URL confirmation: user must set https://portal.fridayanalytics.org in auth Advanced settings; production redirect wildcard is already present. No DNS changes.
- [x] Phase 0/1 close-out: shared exact document footer, reports/dossiers/CSV/ZIP exports and documentation updated; live attribution guidance corrected by 0013. No current output rows or stored exports found. No legacy visible product name or hard-coded hosting URL in active source/docs. 22 unit tests passed; public auth/portal footer checked; build OK. Applied migration history and immutable originals preserved.
- [x] Phase 2: Library data/rules (0014) — documents + append-only document log, output/brief sync, share/withdraw/void, re-hashed downloads, private library storage, staff Library screen. SQL exit checks saved in tests/sql/portal_library_test.sql; not executed (no privileged test connection).
- [x] Phase B: Brand v2.0 pass — tokens (3 themes), self-hosted fonts, BrandLogo (placeholder, TODO official SVGs), favicon set, shell/strip/footer, gradient sign-in/invite/landing/portal hero, kickers, status chips with dots.
- [x] Brand assets swapped (official logos and Lens icons)
- [x] Phase 3: Client portal screens
- [x] Phase 4: Research data/rules (0016, 0017); full SQL checks saved, need signed-gate fixtures
- [ ] Phase 3 SQL checks 1–3 — outstanding (need authenticated role switch)
- [x] Phase 5: Research screens/worker API (0018 empty by mistake, 0019, 0020); includes U4 connector contract and U5 quality controls inside the worker API
- [ ] Phase 4 gate-based SQL checks and Phase 5 full worker simulation (tests/sql/research_worker_test.sql) — outstanding: need a signed-G1/G2 engagement and a service-role test connection
- [x] Phase 6: Vaults (0021, 0022) — vault config/events/outbox, offline rules, Vaults page, sidebar panel, U3 correction 0023 makes document/output/capture copies inert; Cloud Vault setup SQL at docs/vault/cloud-vault-fa_portal-setup.sql (manual run)
- [ ] Phase 6 SQL checks V2, V3 (need function execute rights), V6–V7 (need signed-G1/G2 plan fixtures; V5 retired by U3) — outstanding
- [ ] Cloud Vault access route decision (direct vs HTTPS relay) and secrets — waits on user

## Reference documents (docs only; nothing built from them until each "Go")
- Master build plan v2: docs/planning/FA-Portal-Master-Build-Plan-v2.md
- Instructions for Phase 7 to U14: docs/planning/FA-Portal-Lovable-Instructions-Phase7-to-U14.md
- U6 methodology checkpoints checklist: docs/planning/U6-Methodology-Checkpoints-Build-Checklist.md

## Order after Phase 6 (every item waits for "Go")
1. [x] Phase 7 SOP and clock engine (0024–0026) — clocks, SOP versions, pauses, alerts, Turnaround card. Outstanding: SQL checks C1–C2, C4b–C4d, C5–C6 in tests/sql/sop_clocks_test.sql need a privileged test connection; real SOP targets, holidays, escalation chains wait on user
2. [x] Phase 8 Management screens — built (0027); SQL checks saved in tests/sql/management_screens_test.sql, unrun
3. [x] U8 Framework library and universal standard (before U6 and U7) — built (0028); SQL checks saved in tests/sql/framework_library_test.sql, unrun
4. [~] U3 Storage split — files part built 3 Nov 2026 (0029): library files on DarkNight only, live fetch + SHA-256 re-check, offline message, cloud uploads refused, client uploads switched to email-to-staff. Still open: move 218 existing capture-evidence files per docs/vault/u3-evidence-move-plan.md (waits for approval); engagement outputs still generated into cloud storage (location dropped from library, staff record DarkNight location); portal data move to Namecheap deferred until connection proven; DarkNight gateway must serve GET /v1/library/{path}. Original scope: no report or evidence file in the cloud; DarkNight holds all reports and evidence, cloud holds portal data only — decided 3 Nov 2026: the Namecheap PostgreSQL schema `fa_portal` is that portal-data home (clients, users, tiers, engagements, billing, activity); downloads fetch live from DarkNight and re-check SHA-256, else "Temporarily unavailable, please try again later" — waits for Go
   - [x] U3 remainder, plan steps 1-5 (6 Nov 2026; 0052, 0053): owner-only logged evidence move freeze (worker upload 423 + database refuses new artefact rows/browser evidence uploads while on); move job asks DarkNight to receive each artefact under its existing path; database verifies only on matching SHA-256, first mismatch stops the run and names the artefact; "transferred" custody event per verified artefact; case/dossier/transcript/item/offline reads switch to live DarkNight + re-hash only once verified, others show "Not yet moved"; engagement outputs written to DarkNight only (hash-qualified home_path; cloud locations refused). Contract docs/vault/u3-evidence-move-gateway-contract.md; checks tests/sql/u3_evidence_move_test.sql (Part A run and passed, A5 skipped — no output rows; Part B B1–B9 saved, unrun)
   - [ ] Move cannot run: "DarkNight gateway not connected" until the secure route (C2) is decided and darknight_route is set by an approved migration
   - [ ] Step 6 (remove cloud copies after a second full re-hash pass) — waiting for the owner's separate written approval; nothing in the cloud is deleted or changed
   - [ ] Count check: 213 artefact rows vs 218 cloud files — 217 evidence files plus 1 older output file under projects/; 4 evidence files have no artefact row and are not in the move; owner to decide
   - [ ] Capture worker must write to DarkNight directly (U4) before the freeze can be switched off for good
5. [x] U4 remainder — built 5 Nov 2026 (0032 empty by mistake, 0033, 0034): requirements register on the Collect tab fed by the signed brief (REQ-nnn IDs, platform, accounts/keywords, languages, window, legal basis; append-only versions; refused outside the brief in force); Start refused until G2 signed and register marked complete; every new capture must link to an in-force requirement (off-register refused and logged); full provenance stored; DarkNight path from the single SAMPLE FA-STD-001 naming function; worker job now carries the register; test adapters are registry rows only. SQL checks in tests/sql/u4_requirements_register_test.sql: Part A run and passed, Part B unrun (needs signed-gate fixture). Further connectors beyond SocialCrawl not added (none requested)
6. [x] U5 remainder — built 5 Nov 2026 (0035); see section below
7. [x] U6 Methodology checkpoints — built 5 Nov 2026 (0036, 0037); see section below
8. [ ] Phase 9 Hardening and full test run — waits for Go
9. [x] U1 Membership tiers and seats — built 6 Nov 2026 (0038, 0039): client logins are administrators (issued by FridayAnalytics only) or users (invited by client administrators); real seat rule = active logins + unexpired pending invitations, refused at invite/resend/reactivate with seats used and limit; client with no tier can only have administrators; 2-administrator cap unchanged; non-administrators see tier and seats only; Administration > Team shows Users with invite/deactivate/reactivate; report access by tier set by owner/Curator/Management in Library (append-only versions), unset = every tier, with "Report access by tier not yet set" note. SQL: tests/sql/u1_tiers_seats_test.sql Part A run and passed, S1–S10 unrun (need auth-user fixtures)
10. [x] U2 Pricing, upgrade requests and billing — built 5 Nov 2026 (0030, 0031): client Pricing and Billing tabs, upgrade requests with staff Billing inbox badge, owner/Management pricing editor (placeholder Tier 1–3, "Price on request", RM/monthly), invoices Draft→Issued→Paid/Void with never-reused numbers, tier change after paid invoice refused below seats used, append-only logs, A4 invoice PDF. SQL checks saved in tests/sql/u2_billing_test.sql (unrun). Seat count replaced by U1's rule (active + unexpired pending)
11. [x] U7 Early warning platform — built 6 Nov 2026 (0040, 0042): staff screen /early-warning; five signals scored against the in-force Rabat / DSP / UN-FAAC version from the Frameworks library, each citing captures; thresholds per signal and level (all "Threshold not set"; unset never fires); alerts to analysts only; analyst confirm/dismiss logged; Watch→portal, Warning→portal+email, Urgent→portal+email+Telegram enforced by trigger; email/Telegram build dispatch records only, nothing sent, "Not configured"; recipients start empty; confirmed alert → client notice on portal Dashboard; briefing location on DarkNight only (live fetch + SHA-256, offline message); hand-over logged; briefing template is one Sample placeholder (document samples). All append-only. SQL: tests/sql/u7_early_warning_test.sql Part A run and passed, Part B unrun. Note: signals are refused until Rabat/DSP/UN-FAAC have Curator-approved versions.
12. [x] U9 Link analysis — built 6 Nov 2026 (0041, 0042): staff screen /links with Cytoscape graph (expand, time filter, evidence behind each link, centrality, clusters, coordinated bursts → Early warning); graph data read live from DarkNight only, gateway contract in docs/link-analysis/gateway-contract.md, fake gateway + Sample dataset at /links?preview=sample, offline message when unreachable; links without cited captures hidden; database stores only identifiers: merge decisions (analyst confirm/reject, logged) and released-graph references (refused unless the report is released); clients see only released graphs on the portal Dashboard; coordination threshold "Threshold not set". Merges and releases record the universal-standard version and are refused until it is Curator-approved. SQL: tests/sql/u9_link_analysis_test.sql Part A run and passed, Part B unrun.
13. [ ] U11 Narrative and coordination detection (needs U7, U8, U9) — waits for Go
14. [ ] U12 Unified evidence search (needs U4, U5, U11) — waits for Go
15. [ ] U13 Wider source coverage, Telegram public channels/groups and WhatsApp channels first (needs U4, U5) — waits for Go
16. [ ] U10 Analyst browser capture (optional) — waits for Go
17. [ ] U14 Executive agent gateway (needs U8) — waits for Go
18. [ ] Final hardening pass — waits for Go

## Open decisions
- [RESOLVED 3 Nov 2026] Namecheap database role under U3: the Namecheap PostgreSQL (database `fridzdmo_DarkVault`, role `fridzdmo_FAVault`, schema `fa_portal`) holds PORTAL DATA — clients, users, tiers, engagements, billing, activity. Reports and evidence stay on DarkNight only (U3). Every other decision below stays parked until the user raises it.
- Secure route from the portal to DarkNight
- Cloud Vault access route (direct or HTTPS relay) and its secrets
- Prices, currency and billing period
- [RESOLVED 6 Nov 2026] U1 seat counting: administrators count as seats (confirmed as built).
- [RESOLVED 6 Nov 2026] U1 client with no tier: cannot add users — administrators only until a tier is set (confirmed as built).
- [RESOLVED 6 Nov 2026] U1 report access by tier: may be set by owner, Curator and Management (confirmed as built).
- [RESOLVED 6 Nov 2026] Which reports belong to each tier: staff set this in the system through the Library tier tick boxes; nothing to build or decide here — the "Report access by tier not yet set" note stays until they do.
- [RESOLVED 6 Nov 2026] Final tier names and seat limits: decided later as part of membership tiering and pricing (with the U2 prices); keep the placeholders Tier 1/2/3 with 3 / 10 / unlimited seats.
- FA-STD-001 naming
- Universal standard v1 is a Sample draft awaiting Curator edit/approval; wiring into the report builder waits for U6
- Retention periods
- Early warning (U7): thresholds per signal and level; which analysts get email/Telegram alerts; briefing template; who may change thresholds/recipients (built as owner, Curator, Management); email sender setup (EW_EMAIL_SENDER_DOMAIN) and Telegram connection; approved versions of Rabat, DSP and UN-FAAC in the Frameworks library (signals refused until then)
- Link analysis (U9): coordination thresholds (minimum accounts, window minutes); the secure DarkNight route that will serve the graph gateway; Curator approval of the universal standard (merges and graph releases refused until then)
- First framework library entries
- Phase 5 defaults: auto-suspend after 5 rejected items in 60 minutes, language list, item types
- Real SOP targets and holiday calendar
- (OPEN) Unrun SQL checks (Phase 3 checks 1–3; Phase 4 gate checks; Phase 5 worker simulation; Phase 6 V2, V3, V5–V7; U1 S1–S10; U5 Part B; U6 Part B): need a test connection with the service role and a test engagement with G1 and G2 signed. Whether a test connection that can create test accounts will be provided is still open — no decision as at 6 Nov 2026.

- [x] Rechecked approved implementation in order; tightened output provenance/storage/log guards and added real hash-mismatch tests

- [x] FA Portal identity and six-workspace navigation; existing routes retained
- [x] Sources, home references and custody extensions with restrictive policies
- [x] DarkNight integration UI, gateway calls, browser hashing and device-only exports
- [x] Clients/projects, guarded memberships, versioned briefs/criteria, shared evidence, assessments, outputs and log
- [x] Projects/client screens, case linking, outputs and dashboard
- [x] Verdict/file-safety tests, security review, signed-in brief/link/assessment/report delivery/download-log checks and phone layout
- [ ] Live DarkNight verification — requires an enabled, reachable gateway URL accepting the user token

- [x] Date range filter on Published timeline (from/until pickers, KL calendar days, clear button, count of shown items)
- [x] Auto-generated, incremental case (YEAR-NNN) and incident (NN) numbers — read-only fields, re-derived at submit time to prevent collisions
- [x] Reviewed database helper warnings; new authorization helpers require signed-in execution for RLS, trigger-only helpers are not callable
- [x] Engagements per FA-CEF V1.10 replace the first projects design: Curator role, gates G0-G5 enforced by the database, signed brief with amendments, registers, analyst decisions with second reader, tiers, outputs that report against the brief, G5 release (drizzle 0005-0007)
- [ ] (Open) Curator decisions: client-facing pricing and tiers; retention wording; whether G5 stays HELD for external clients by default; default S3 thresholds
- [ ] (Open) Client portal (rules in place, no screens); PDF rendering for the executive brief

## Open decisions from U2 (5 Nov 2026)
- Tier names, prices and contents: names and seat limits are decided later as part of membership tiering and pricing (6 Nov 2026); keep the placeholders "Tier 1/2/3" and "Price on request" until then. Prices, currency and billing period stay open.
- Seat limits: placeholders 3 / 10 / unlimited kept (the agreed U1 counts, confirmed 6 Nov 2026); final limits wait for the membership tiering and pricing decision.
- Who may run billing: built as owner and Management only (not Curator/analyst)
- Partial payments: not supported; payment must equal the invoice total
- A paid invoice cannot be voided; credit notes not built
- First tier for a client can be set without an invoice; later changes need a paid invoice
- Invoice number format FA-INV-YYYY-NNNNN; tax/SST lines not included

## Open decisions from U4 (5 Nov 2026)
- FA-STD-001 final naming (replace public.research_fa_std001_name_sample only)
- Who may edit the register (now: engagement lead, lead analyst, Curator, owner) and who may mark it complete (now: engagement lead, Curator, owner)
- Whether captures must also fall inside the requirement time window by post date (connector does not yet send a post date)
- Brief wording-to-code mapping for platforms/languages (e.g. "YouTube" counted as Google)

## U5 remainder — built 5 Nov 2026
- Rejection-rate dashboard per connector (staff only, `/rejections`), migration 0035. Phase 5 defaults (5 rejects / 60 min) confirmed and shown from connector settings. SQL Part A run; Part B (suspension simulation, non-staff refusal) not run — `tests/sql/u5_rejection_dashboard_test.sql`.

## U6 Methodology checkpoints — built 5 Nov 2026 (needs live fixture testing)
- V1, V2, Q1, Q2, R, C plus G0 conflict declaration, findings, second review, report builder and methodology statement, staff exposure/training. Migrations 0036, 0037. Screen: engagement → Checkpoints.
- SQL Part A run; Part B behaviour checks not run (no engagements exist; test access cannot sign in as users) — `tests/sql/u6_methodology_checkpoints_test.sql`.
- Open (waits on user): FA-STD-001 naming wording, retention periods, training record format, methodology statement wording (Curator), Curator approval of universal standard v1 (still Sample), client portal display of released methodology statements.

- U7/U9 decisions (2026-11-06): owner/Curator/Management confirmed as settings editors; U7 signal thresholds and U9 coordination thresholds are admin-set 0–20 sliders (whole numbers, enforced by the database).

## U11 Narrative and coordination detection — built 6 Nov 2026
- Staff `/narratives` (Sample at `/narratives?preview=sample`): clusters with timeline (volume, platforms, new accounts), coordination findings (near-identical text, same links, new-account bursts), analyst name/confirm dialogs, threshold dialog (counts 1–20; windows 1 min–72 h). Gateway contract `docs/narratives/gateway-contract.md`.
- Migrations 0045 (tables, guards, functions), 0046 (gateway-feed functions service-role only).
- Database: analyst-only confirmations (row guard on every insert), captures cited, standard version recorded, nothing confirmed while a threshold is unset, confirmed coordination feeds U9 (lnk_events + service-role feed) and U7 (ew_record_signal; refusals logged).
- SQL `tests/sql/u11_narratives_test.sql`: Part A RUN, passed; Part B NOT RUN (no test-account connection, no approved universal standard).
- Open: similarity/time-window/account thresholds; languages beyond Malay and English; myth and scenario identifier list in the universal standard.

## U12 Unified evidence search — built 6 Nov 2026
- Staff `/evidence-search` (Sample at `?preview=sample`): keyword (Malay and English), meaning and image modes; filters platform, date, engagement, narrative, entity, verification; saved searches; Curator promotion to a monitoring requirement linked to an active U4 register requirement. Contract `docs/search/gateway-contract.md`.
- Migration 0047. Access filter `srch_visible` runs as the caller under row rules; results without a visible capture are dropped and counted. Content types start empty ("No content types chosen yet").
- SQL `tests/sql/u12_unified_search_test.sql`: Part A RUN, passed; Part B NOT RUN (needs multi-user test accounts).
- Open: which content types to index first.

## U13 Wider source coverage — built 6 Nov 2026
- Staff `/connectors`: registry with Certified / Configured / Approved-in-brief states; Curator certification dialog (8 required checks); engagement source approval against the signed brief (G0) with legal basis. Doc `docs/connectors/connector-design-standard.md`.
- Migrations 0048, 0049. Seven new rows (Telegram public, WhatsApp channels, YouTube, Reddit, Local forum (not chosen), News sites, Blogs), all "Not certified" / "Not configured" and suspended. Database refuses activation until certified for the current version and configured, and refuses captures until certified, configured and approved in the brief.
- SQL `tests/sql/u13_wider_sources_test.sql`: Part A RUN, passed; Part B NOT RUN.
- Open: order of sources after Telegram; which local forums; the connector design standard wording (checklist built from existing capture rules); widening the capture/register platform lists when the first new connector is certified.

## U10 Analyst browser capture (portal side) — built 6 Nov 2026
- Manual connector row `analyst_browser` (Not certified, Not configured; shown on `/connectors`), intake `manual_capture_submit`, vault-write check `manual_capture_vault_write`, extension spec `docs/extension/analyst-browser-capture.md`. Migration 0050.
- Database: no capture without an active register requirement; collector is the signed-in analyst (never a client); certified/configured/brief-approved connector required; hashes at capture required; vault write sets verified itself by comparing hashes; append-only; captures start in quarantine.
- SQL `tests/sql/u10_manual_capture_test.sql`: Part A RUN, passed; Part B NOT RUN.
- Open: extension built outside Lovable; research run type for promoting manual captures into the standard validation queue.

## U14 Executive agent gateway (portal side) — built 6 Nov 2026
- Owner/Management screen `/executive-agent`: access list (starts "No executives have access"), grant/remove dialogs, question-and-answer log. No chat view. Contract `docs/agent/gateway-contract.md`. Migration 0051.
- Database: only owner/Management change access; staff only (never client logins); engagements limited to what the person can already see, re-checked on every use (`exec_scope`); log written only by the service role; log refused outside scope, without citations (unless confidence "none") or without the standard version in force. Agent has no other write path.
- SQL `tests/sql/u14_executive_agent_test.sql`: Part A RUN, passed; Part B NOT RUN.
- Open: which executives get access; whether the portal gets a chat view; Telegram-to-portal account mapping (kept on the Mac Studio).

## Access levels (6 Nov 2026)
- [x] Five access levels, per-level menus and Account section (0055): SuperAdmin / FA Staff / Client Admin / Client Staff / Members mapped from existing data; database menu `access_menu()` drives staff route guards and portal tabs (direct URLs refused with a clear message); SuperAdmin-only level switching, no self change, last active SuperAdmin protected; append-only level log and admin-action log with "User activity"; Members invited by SuperAdmin/Management, read only reports ticked "Members" in the Library; Account (profile, email change, password, sign out other sessions); Users and access screen (SuperAdmin all, Management Members, Client Admin own Client Staff). Docs: docs/access-levels.md. SQL: tests/sql/access_levels_test.sql Part A run and passed; Part B B1–B9 unrun (need auth-user fixtures)
- [ ] Account emails (reset links, email-change confirmation) show "Not configured" until email sending is set up and the ACCOUNT_EMAILS_ENABLED server setting is added — waits on owner
- [x] Create accounts (0056): SuperAdmin "Create account" for all five levels on Users and access (Management: Members), recorded single-use invitations, pending list with resend/cancel, all logged; caps and email reuse refused in the database. SQL C1–C6 added to tests/sql/access_levels_test.sql (Part A run and passed; Part B unrun — need auth-user fixtures)

- 2026-11-11 — One-off fresh-start reset (migration 0059): cleared clients, client users/invitations, engagements, capture jobs, activity/admin/level logs, housekeeping log and test login test-portal-admin@example.invalid. Kept: owner SuperAdmin login, all configuration (tiers, frameworks, connectors, SOPs, vault/app settings), and the evidence chain (11 cases, 14 incidents, 14 accounts, 33 items, 213 artefact rows, 448 custody events, 80 subject profiles, 2 sources); 218 storage files untouched; all 110 block_mutation guards confirmed enabled.

- 2026-11-11 — U7 set-up: thresholds 5/10/15 (Watch/Warning/Urgent) on all five signals; owner also holds Curator; Sample versions of Rabat, Dangerous Speech and UN Framework approved. End-to-end alert test BLOCKED: Home Vault offline (no report in 15 min) and no engagement with signed G1/G2 + register, so no capture can be cited.
- [ ] Real DarkNight connection + switch off fake gateway + Vaults Test connection — BLOCKED: notify.fridayanalytics.org is delegated to the email service; needs a separate address and tunnel/port choice.
- [ ] Invitation email to hafidz@fridayanalytics.org — waiting on email domain hookup and access level.
- 2026-11-11 — Connected notify.portal.fridayanalytics.org and scaffolded all six branded authentication emails; activation awaits DNS verification and publishing. Account-email feature flag and custom invitation sending remain separate follow-up work; no invitation was sent.
- 2026-11-11: DarkNight real connection requested on notify.portal.fridayanalytics.org — BLOCKED: that address is now the email sender (delegated to the email service); needs a separate address (e.g. darknight.fridayanalytics.org) and tunnel/port choice.

- 2026-11-11 DarkNight live route: decided Tailscale Funnel (*.ts.net address; custom vault.fridayanalytics.org not possible with Funnel). Receiver + Mac installer in gateway/darknight_receiver/; Vaults Test connection now calls DarkNight /health. OPEN (waiting on owner): install on home Mac, send the .ts.net address to save as the DarkNight address. NEXT after live: capture worker writes files straight to DarkNight (needs a database change so new artefacts are recorded as home-held).
- 2026-11-11 Cloud Vault switched to the app's own Supabase database (Namecheap PostgreSQL dropped); Vaults card + Test connection updated.

- [x] 2026-12-08 — Concept and Proposal stages ahead of phase 0 Brief (new projects start at Concept, existing stay at Brief); client state Lead / Prospect / Engaged / Secured / Lost / Deferred.
  Migration 0079: gates refused before Brief; no move back once a gate is signed; phase clock runs only at Brief. SQL: tests/sql/project_stage_client_state_test.sql.
- [x] 2026-12-08 — Concept and Proposal documentation on the engagement Overview: editable notes per stage and attached files (private, hash-checked on download, removal keeps the record).
  Migration 0080; private storage area `project-stage-files` (50 MB per file). SQL: tests/sql/project_stage_documentation_test.sql.
- [x] Home dashboard: clients, open projects and their stage/phase (phase from sla_project_phase)
