CREATE OR REPLACE FUNCTION public.stage_docs_can_edit(_user uuid, _project uuid) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT _user IS NOT NULL AND _project IS NOT NULL
     AND (public.can_work_project(_user, _project) OR public.is_active_management(_user));
$$;
REVOKE EXECUTE ON FUNCTION public.stage_docs_can_edit(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.stage_docs_can_edit(uuid, uuid) TO authenticated, service_role;

-- Project id carried in a stage-file path: projects/<project uuid>/<stage>/<sha256>/<file name>
CREATE OR REPLACE FUNCTION public.stage_file_project(_path text) RETURNS uuid
LANGUAGE sql IMMUTABLE SET search_path = public AS $$
  SELECT CASE WHEN split_part(_path,'/',1) = 'projects'
               AND split_part(_path,'/',2) ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
              THEN split_part(_path,'/',2)::uuid END;
$$;

CREATE TABLE public.project_stage_notes (
  project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  stage text NOT NULL CONSTRAINT project_stage_notes_stage_valid CHECK (stage IN ('concept','proposal')),
  summary text NOT NULL DEFAULT '',
  detail text NOT NULL DEFAULT '',
  notes text NOT NULL DEFAULT '',
  updated_by uuid,
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (project_id, stage)
);
REVOKE ALL ON public.project_stage_notes FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.project_stage_notes TO authenticated;
GRANT ALL ON public.project_stage_notes TO service_role;
ALTER TABLE public.project_stage_notes ENABLE ROW LEVEL SECURITY;
CREATE POLICY "stage notes read" ON public.project_stage_notes FOR SELECT TO authenticated
  USING (public.can_access_project(auth.uid(), project_id));
CREATE POLICY "stage notes add" ON public.project_stage_notes FOR INSERT TO authenticated
  WITH CHECK (public.stage_docs_can_edit(auth.uid(), project_id));
CREATE POLICY "stage notes edit" ON public.project_stage_notes FOR UPDATE TO authenticated
  USING (public.stage_docs_can_edit(auth.uid(), project_id))
  WITH CHECK (public.stage_docs_can_edit(auth.uid(), project_id));

CREATE OR REPLACE FUNCTION public.project_stage_notes_stamp() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND (NEW.project_id <> OLD.project_id OR NEW.stage <> OLD.stage) THEN
    RAISE EXCEPTION 'A stage record cannot be moved to another project or stage';
  END IF;
  NEW.updated_by := COALESCE(auth.uid(), NEW.updated_by);
  NEW.updated_at := now();
  RETURN NEW;
END $$;
CREATE TRIGGER project_stage_notes_stamp BEFORE INSERT OR UPDATE ON public.project_stage_notes
  FOR EACH ROW EXECUTE FUNCTION public.project_stage_notes_stamp();

CREATE TABLE public.project_stage_files (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id uuid NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  stage text NOT NULL CONSTRAINT project_stage_files_stage_valid CHECK (stage IN ('concept','proposal')),
  file_name text NOT NULL CONSTRAINT project_stage_files_name_valid CHECK (length(btrim(file_name)) BETWEEN 1 AND 255),
  storage_path text NOT NULL UNIQUE,
  sha256 text NOT NULL CONSTRAINT project_stage_files_sha_valid CHECK (sha256 ~ '^[0-9a-f]{64}$'),
  size_bytes bigint NOT NULL CONSTRAINT project_stage_files_size_valid CHECK (size_bytes > 0),
  mime_type text,
  description text NOT NULL DEFAULT '',
  uploaded_by uuid,
  uploaded_at timestamptz NOT NULL DEFAULT now(),
  removed_at timestamptz,
  removed_by uuid
);
CREATE INDEX project_stage_files_project ON public.project_stage_files(project_id, stage);
REVOKE ALL ON public.project_stage_files FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.project_stage_files TO authenticated;
GRANT ALL ON public.project_stage_files TO service_role;
ALTER TABLE public.project_stage_files ENABLE ROW LEVEL SECURITY;
CREATE POLICY "stage files read" ON public.project_stage_files FOR SELECT TO authenticated
  USING (public.can_access_project(auth.uid(), project_id));
CREATE POLICY "stage files add" ON public.project_stage_files FOR INSERT TO authenticated
  WITH CHECK (public.stage_docs_can_edit(auth.uid(), project_id));
CREATE POLICY "stage files remove" ON public.project_stage_files FOR UPDATE TO authenticated
  USING (public.stage_docs_can_edit(auth.uid(), project_id))
  WITH CHECK (public.stage_docs_can_edit(auth.uid(), project_id));

CREATE OR REPLACE FUNCTION public.project_stage_files_guard() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.storage_path NOT LIKE 'projects/' || NEW.project_id::text || '/' || NEW.stage || '/' || NEW.sha256 || '/%' THEN
      RAISE EXCEPTION 'The file location does not match this project, stage and SHA-256';
    END IF;
    NEW.uploaded_by := COALESCE(auth.uid(), NEW.uploaded_by);
    NEW.uploaded_at := now();
    NEW.removed_at := NULL;
    NEW.removed_by := NULL;
    RETURN NEW;
  END IF;
  IF ROW(NEW.id, NEW.project_id, NEW.stage, NEW.file_name, NEW.storage_path, NEW.sha256, NEW.size_bytes, NEW.mime_type, NEW.description, NEW.uploaded_by, NEW.uploaded_at)
     IS DISTINCT FROM
     ROW(OLD.id, OLD.project_id, OLD.stage, OLD.file_name, OLD.storage_path, OLD.sha256, OLD.size_bytes, OLD.mime_type, OLD.description, OLD.uploaded_by, OLD.uploaded_at) THEN
    RAISE EXCEPTION 'An attached file record cannot be changed; attach a new file instead';
  END IF;
  IF OLD.removed_at IS NOT NULL THEN
    RAISE EXCEPTION 'This file is already marked as removed';
  END IF;
  NEW.removed_at := now();
  NEW.removed_by := auth.uid();
  RETURN NEW;
END $$;
CREATE TRIGGER project_stage_files_guard BEFORE INSERT OR UPDATE ON public.project_stage_files
  FOR EACH ROW EXECUTE FUNCTION public.project_stage_files_guard();

-- Storage: private bucket project-stage-files, hash-qualified paths, no overwrite and no delete (no such policies).
CREATE POLICY "stage files storage read" ON storage.objects FOR SELECT TO authenticated
  USING (bucket_id = 'project-stage-files' AND public.can_access_project(auth.uid(), public.stage_file_project(name)));
CREATE POLICY "stage files storage upload" ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'project-stage-files'
    AND split_part(name,'/',3) IN ('concept','proposal')
    AND split_part(name,'/',4) ~ '^[0-9a-f]{64}$'
    AND public.stage_docs_can_edit(auth.uid(), public.stage_file_project(name)));

-- Management stays blocked from writing evidence, library and framework files; only stage documents are exempt.
ALTER POLICY "FA Management no storage writes" ON storage.objects
  WITH CHECK (bucket_id = 'project-stage-files' OR NOT public.has_role(auth.uid(),'management'));