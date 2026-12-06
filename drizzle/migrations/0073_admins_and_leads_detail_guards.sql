CREATE OR REPLACE FUNCTION public.project_case_check()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NOT public.gate_signed(NEW.project_id, 'G1') THEN
      RAISE EXCEPTION 'No case folder is linked before the mandate is confirmed (G1)';
    END IF;
    NEW.voided_at := NULL; NEW.void_note := NULL; NEW.voided_by := NULL;
    RETURN NEW;
  END IF;

  -- Authorised admins and the engagement lead may revise the explanatory note only.
  -- Every other column, including the void fields, must remain byte-for-byte equal.
  IF OLD.voided_at IS NULL
     AND public.can_edit_engagement_details(auth.uid(), NEW.project_id)
     AND (to_jsonb(NEW) - 'note') IS NOT DISTINCT FROM (to_jsonb(OLD) - 'note') THEN
    RETURN NEW;
  END IF;

  -- Otherwise retain the original rule: an active link can only be voided, once,
  -- with a note. A note correction cannot be combined with voiding.
  IF NEW.project_id <> OLD.project_id OR NEW.case_id <> OLD.case_id OR NEW.linked_at <> OLD.linked_at
     OR NEW.linked_by IS DISTINCT FROM OLD.linked_by OR NEW.note IS DISTINCT FROM OLD.note OR OLD.voided_at IS NOT NULL THEN
    RAISE EXCEPTION 'A case link can only be voided, once, with a note';
  END IF;
  IF NEW.voided_at IS NULL OR length(trim(coalesce(NEW.void_note, ''))) = 0 THEN
    RAISE EXCEPTION 'Voiding a case link needs a note';
  END IF;
  NEW.voided_by := auth.uid();
  RETURN NEW;
END; $$;

CREATE OR REPLACE FUNCTION public.project_item_check()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE c text;
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NOT public.design_ready(NEW.project_id) THEN
      RAISE EXCEPTION 'No candidates until the design is approved and current (G2)';
    END IF;
    IF public.gate_signed(NEW.project_id, 'G3', NEW.cycle_no) THEN
      RAISE EXCEPTION 'Cycle % is read-complete (G3); open a delta cycle', NEW.cycle_no;
    END IF;
    c := public.project_item_case(NEW.item_kind, NEW.item_id, NEW.evidence_ref_id);
    IF c IS NULL OR NOT EXISTS (SELECT 1 FROM public.project_cases pc
         WHERE pc.project_id = NEW.project_id AND pc.case_id = c AND pc.voided_at IS NULL) THEN
      RAISE EXCEPTION 'The item''s case is not linked to this engagement (scope control)';
    END IF;
    NEW.voided_at := NULL; NEW.void_note := NULL; NEW.voided_by := NULL;
    RETURN NEW;
  END IF;

  -- Only these recorded screening details may be revised in place. Evidence links,
  -- identity, cycle, timestamps and void state are deliberately not removable here.
  IF OLD.voided_at IS NULL
     AND public.can_edit_engagement_details(auth.uid(), NEW.project_id)
     AND (to_jsonb(NEW) - 'screen_score' - 'matched_terms' - 'source_line' - 'chunk_no' - 'note')
       IS NOT DISTINCT FROM
         (to_jsonb(OLD) - 'screen_score' - 'matched_terms' - 'source_line' - 'chunk_no' - 'note') THEN
    RETURN NEW;
  END IF;

  -- Otherwise retain the original rule: only voiding, once, with a note.
  IF to_jsonb(NEW) - 'voided_at' - 'void_note' - 'voided_by'
     IS DISTINCT FROM to_jsonb(OLD) - 'voided_at' - 'void_note' - 'voided_by' OR OLD.voided_at IS NOT NULL THEN
    RAISE EXCEPTION 'A candidate can only be voided, once, with a note';
  END IF;
  IF NEW.voided_at IS NULL OR length(trim(coalesce(NEW.void_note, ''))) = 0 THEN
    RAISE EXCEPTION 'Voiding a candidate needs a note (duplicates and withdrawn items are voided, never removed)';
  END IF;
  NEW.voided_by := auth.uid();
  RETURN NEW;
END; $$;