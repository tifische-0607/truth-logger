import { Link } from '@tanstack/react-router';
import { useQuery } from '@tanstack/react-query';
import { Briefcase, Building2 } from 'lucide-react';

import { supabase } from '@/integrations/supabase/client';
import { PHASES, plural, useClientsAndProjects } from '@/lib/projects';
import { stageName } from '@/lib/project-stage';
import { PIPELINE_KEYS, countByPosition, isOpenProject, positionOf, type PortfolioPosition } from '@/lib/portfolio';
import { ProjectStatusChip } from '@/components/projects/ProjectRow';
import { ClientClassificationLabel } from '@/components/projects/ClientClassification';
import { ClientStateLabel } from '@/components/projects/ClientState';
import { cn } from '@/lib/utils';

function positionLabel(p: PortfolioPosition, short = false): string {
  if (p === null) return 'Phase not available';
  if (typeof p === 'string') return stageName(p);
  const name = PHASES.find(x => x.n === p)?.name ?? '';
  return short ? name : `Phase ${p} · ${name}`;
}

/** Clients, their open projects and where each one stands. Phases come from the database's own phase rule. */
export function PortfolioDashboard() {
  const data = useClientsAndProjects();
  const clients = data.data?.clients ?? [];
  const open = (data.data?.projects ?? []).filter(p => isOpenProject(p.status));
  const numbered = open.filter(p => positionOf(p.stage, 0) !== 'concept' && positionOf(p.stage, 0) !== 'proposal').map(p => p.id).sort();

  const phases = useQuery({
    queryKey: ['portfolio-phases', numbered],
    enabled: numbered.length > 0,
    queryFn: async () => {
      const rows = await Promise.all(numbered.map(async id => {
        const { data: r, error } = await supabase.rpc('sla_project_phase', { _project: id });
        if (error) throw error;
        const phase = (r as { phase?: unknown } | null)?.phase;
        return [id, typeof phase === 'number' ? phase : null] as const;
      }));
      return Object.fromEntries(rows) as Record<string, number | null>;
    },
  });

  const where = (p: { id: string; stage: string }) => positionOf(p.stage, phases.data?.[p.id] ?? null);
  const counts = countByPosition(open.map(where));
  const withOpen = clients.filter(c => open.some(p => p.client_id === c.id)).length;
  const finished = (data.data?.projects.length ?? 0) - open.length;
  const sorted = [...clients].sort((a, b) =>
    Number(open.some(p => p.client_id === b.id)) - Number(open.some(p => p.client_id === a.id)) || a.name.localeCompare(b.name));

  return (
    <section aria-labelledby="portfolio-h" className="mb-6 space-y-5">
      <div className="flex flex-wrap items-end justify-between gap-3">
        <div>
          <h2 id="portfolio-h" className="font-display text-xl font-medium">Clients and open projects</h2>
          <p className="text-muted-foreground text-sm">Where every open project stands, from Concept to Monitor.</p>
        </div>
        <Link to="/projects" className="text-primary min-h-11 content-center text-sm font-medium hover:underline">All projects</Link>
      </div>

      {data.error ? <p role="alert" className="text-failed-foreground text-sm">{data.error instanceof Error ? data.error.message : 'Could not load clients and projects'}</p> : null}
      {phases.error ? <p role="alert" className="text-failed-foreground text-sm">Phases could not be loaded just now; stages are still shown.</p> : null}

      <div className="grid grid-cols-2 gap-4 lg:grid-cols-4">
        {[
          ['Clients', clients.length, `${withOpen} with open projects`],
          ['Open projects', open.length, finished ? `${finished} delivered or closed` : 'None delivered or closed'],
          ['Before the brief', (counts.get('concept') ?? 0) + (counts.get('proposal') ?? 0), 'Concept and Proposal'],
          ['In numbered phases', numbered.length, 'Phase 0 Brief to 10 Monitor'],
        ].map(([label, value, note]) => (
          <div key={label} className="panel p-5">
            <div className="text-muted-foreground text-sm">{label}</div>
            <div className="font-display mt-1 text-3xl font-medium tabular-nums">{data.isLoading ? '…' : value}</div>
            <div className="text-muted-foreground mt-1 text-xs">{note}</div>
          </div>
        ))}
      </div>

      <div className="panel p-5">
        <h3 className="font-semibold">Open projects by stage and phase</h3>
        <ol className="mt-4 grid grid-cols-3 gap-2 sm:grid-cols-5 lg:grid-cols-7 2xl:grid-cols-[repeat(13,minmax(0,1fr))]">
          {PIPELINE_KEYS.map(k => {
            const n = counts.get(k) ?? 0;
            return (
              <li key={String(k)} className={cn('rounded-lg px-2 py-3 text-center', n ? 'bg-secondary text-secondary-foreground' : 'bg-muted text-muted-foreground')}>
                <div className="font-display text-2xl font-medium tabular-nums">{n}</div>
                <div className="text-xs font-medium">{positionLabel(k, true)}</div>
                <div className="text-xs">{typeof k === 'number' ? `Phase ${k}` : 'Stage'}</div>
              </li>
            );
          })}
        </ol>
      </div>

      {!data.isLoading && !clients.length && !data.error ? (
        <div className="panel flex flex-col items-center gap-3 px-6 py-10 text-center">
          <Briefcase className="text-muted-foreground size-8" aria-hidden />
          <p className="font-semibold">No clients yet</p>
          <p className="text-muted-foreground text-sm">Clients and their projects appear here once they are added on the Projects page.</p>
        </div>
      ) : null}

      <div className="grid gap-4 xl:grid-cols-2">
        {sorted.map(c => {
          const mine = open.filter(p => p.client_id === c.id);
          return (
            <article key={c.id} className="panel overflow-hidden" aria-labelledby={`pf-${c.id}`}>
              <div className="bg-muted/50 flex flex-wrap items-center justify-between gap-3 border-b px-5 py-3">
                <Link to="/clients/$clientId" params={{ clientId: c.id }} className="flex min-h-11 min-w-0 items-center gap-2 hover:underline">
                  <Building2 className="size-4 shrink-0" aria-hidden />
                  <span className="min-w-0">
                    <span id={`pf-${c.id}`} className="block font-semibold break-words">{c.name}</span>
                    <span className="text-muted-foreground block font-mono text-xs">{c.code}</span>
                  </span>
                </Link>
                <span className="flex flex-wrap items-center gap-1.5">
                  <ClientClassificationLabel value={c.classification} />
                  <ClientStateLabel value={c.client_state} />
                  <span className="text-muted-foreground text-xs">{plural(mine.length, 'open project')}</span>
                </span>
              </div>
              {mine.length ? (
                <ul className="divide-border divide-y">
                  {mine.map(p => {
                    const pos = where(p);
                    return (
                      <li key={p.id}>
                        <Link to="/projects/$projectId" params={{ projectId: p.id }} search={{ tab: 'overview' }}
                          className="hover:bg-muted flex min-h-16 flex-wrap items-center justify-between gap-x-4 gap-y-2 px-5 py-3 transition-colors">
                          <span className="min-w-0">
                            <span className="block font-mono text-xs font-bold">{p.code}</span>
                            <span className="block text-sm font-medium break-words">{p.name}</span>
                          </span>
                          <span className="flex flex-wrap items-center gap-2">
                            <span className="rounded-full border px-2.5 py-0.5 text-xs font-semibold">
                              {pos === null && phases.isLoading ? 'Loading phase…' : positionLabel(pos)}
                            </span>
                            <ProjectStatusChip status={p.status} />
                          </span>
                        </Link>
                      </li>
                    );
                  })}
                </ul>
              ) : <p className="text-muted-foreground px-5 py-4 text-sm">No open projects.</p>}
            </article>
          );
        })}
      </div>
    </section>
  );
}
