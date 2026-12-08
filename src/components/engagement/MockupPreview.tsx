import { useQuery } from '@tanstack/react-query';
import { useEffect, useState } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { sha256Hex } from '@/lib/engagement-outputs';
import { STAGE_FILE_BUCKET } from '@/lib/project-stage-docs';
import { errorMessage } from '@/lib/portal-access';

/** Private previews verify the recorded hash before displaying any pixels. */
export function MockupPreview({ path, sha256, name }: { path: string; sha256: string; name: string }) {
  const [url, setUrl] = useState<string | null>(null);
  const image = useQuery({
    queryKey: ['concept-mockup-preview', path, sha256],
    queryFn: async () => {
      const { data, error } = await supabase.storage.from(STAGE_FILE_BUCKET).download(path);
      if (error || !data) throw error ?? new Error('Screenshot unavailable.');
      if (await sha256Hex(await data.arrayBuffer()) !== sha256) throw new Error('Blocked: screenshot SHA-256 does not match the record.');
      return data;
    },
  });
  useEffect(() => {
    if (!image.data) return;
    const next = URL.createObjectURL(image.data);
    setUrl(next);
    return () => URL.revokeObjectURL(next);
  }, [image.data]);
  return (
    <div className="bg-muted flex aspect-video w-full items-center justify-center overflow-hidden rounded-md">
      {url ? <img src={url} alt={`Mockup: ${name}`} className="h-full w-full object-contain" /> : <p className="text-muted-foreground p-3 text-sm" role={image.error ? 'alert' : undefined}>{image.error ? errorMessage(image.error) : 'Loading screenshot…'}</p>}
    </div>
  );
}