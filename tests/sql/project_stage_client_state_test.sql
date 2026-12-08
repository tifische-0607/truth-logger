-- Read-only checks for migration 0079 (project stage ahead of phase 0, client state).
-- Each query returns one row with pass = true.
SELECT 'new projects start at Concept' AS test, column_default = '''concept''::text' AS pass
  FROM information_schema.columns WHERE table_schema='public' AND table_name='projects' AND column_name='stage';
SELECT 'stage limited to concept/proposal/brief' AS test, count(*) = 1 AS pass
  FROM pg_constraint WHERE conname='projects_stage_valid' AND pg_get_constraintdef(oid) ~ 'concept' AND pg_get_constraintdef(oid) ~ 'proposal' AND pg_get_constraintdef(oid) ~ 'brief';
SELECT 'client state limited to the six states' AS test, count(*) = 1 AS pass
  FROM pg_constraint WHERE conname='clients_client_state_valid'
   AND pg_get_constraintdef(oid) ~ 'Lead' AND pg_get_constraintdef(oid) ~ 'Prospect' AND pg_get_constraintdef(oid) ~ 'Engaged'
   AND pg_get_constraintdef(oid) ~ 'Secured' AND pg_get_constraintdef(oid) ~ 'Lost' AND pg_get_constraintdef(oid) ~ 'Deferred';
SELECT 'gates and stage are guarded' AS test, count(*) = 2 AS pass
  FROM pg_trigger WHERE tgname IN ('projects_stage_guard','project_gates_stage_guard') AND tgenabled = 'O';
SELECT 'no phase clock runs before Brief' AS test, count(*) = 0 AS pass
  FROM public.phase_clocks c JOIN public.projects p ON p.id=c.project_id WHERE c.completed_at IS NULL AND p.stage <> 'brief';
SELECT 'no gate is signed before Brief' AS test, count(*) = 0 AS pass
  FROM public.project_gates g JOIN public.projects p ON p.id=g.project_id WHERE p.stage <> 'brief';
