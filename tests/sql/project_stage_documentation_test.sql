-- Read-only checks for migration 0080 (Concept and Proposal documentation and files).
-- Each query returns one row with pass = true.
SELECT 'stage notes and files limited to Concept and Proposal' AS test, count(*) = 2 AS pass
  FROM pg_constraint WHERE conname IN ('project_stage_notes_stage_valid','project_stage_files_stage_valid')
   AND pg_get_constraintdef(oid) ~ 'concept' AND pg_get_constraintdef(oid) ~ 'proposal' AND pg_get_constraintdef(oid) !~ 'brief';
SELECT 'row rules are on for both tables' AS test, count(*) = 2 AS pass
  FROM pg_class WHERE relnamespace = 'public'::regnamespace AND relname IN ('project_stage_notes','project_stage_files') AND relrowsecurity;
SELECT 'nobody signed in can delete stage notes or file records' AS test, count(*) = 0 AS pass
  FROM information_schema.role_table_grants WHERE table_schema='public' AND table_name IN ('project_stage_notes','project_stage_files')
   AND grantee IN ('authenticated','anon') AND privilege_type IN ('DELETE','TRUNCATE');
SELECT 'file records are guarded' AS test, count(*) = 2 AS pass
  FROM pg_trigger WHERE tgname IN ('project_stage_files_guard','project_stage_notes_stamp') AND tgenabled = 'O';
SELECT 'stage files cannot be overwritten or deleted in storage' AS test, count(*) = 0 AS pass
  FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND permissive='PERMISSIVE' AND cmd IN ('UPDATE','DELETE','ALL')
   AND concat(qual,' ',with_check) ~ 'project-stage-files';
SELECT 'Management still cannot write evidence, library or framework files' AS test, count(*) = 1 AS pass
  FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='FA Management no storage writes'
   AND permissive='RESTRICTIVE' AND with_check ~ 'project-stage-files' AND with_check ~ 'management';
SELECT 'every file record sits under its own project, stage and SHA-256' AS test, count(*) = 0 AS pass
  FROM public.project_stage_files WHERE storage_path NOT LIKE 'projects/' || project_id::text || '/' || stage || '/' || sha256 || '/%';
