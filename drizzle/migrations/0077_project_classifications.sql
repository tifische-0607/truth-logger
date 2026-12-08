ALTER TABLE public.projects ADD COLUMN classifications text[];
ALTER TABLE public.projects ADD CONSTRAINT projects_classifications_valid CHECK (
  classifications IS NULL OR (
    cardinality(classifications) BETWEEN 1 AND 5
    AND array_ndims(classifications) = 1
    AND array_position(classifications, NULL) IS NULL
    AND classifications <@ ARRAY['Misinformation','Disinformation','Hate','To Be Determined','None']::text[]
  )
);
COMMENT ON COLUMN public.projects.classifications IS 'User-selected project classifications; NULL preserves legacy projects not yet classified. Existing project edit permissions apply.';