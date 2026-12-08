import { useMutation, useQueryClient } from "@tanstack/react-query";
import { ArrowLeft, ArrowRight, Loader2 } from "lucide-react";
import { toast } from "sonner";

import { supabase } from "@/integrations/supabase/client";
import { Section } from "@/components/engagement/ui";
import { Button } from "@/components/ui/button";
import { errorMessage } from "@/lib/portal-access";
import { PROJECT_STAGES, stageName, stageNeighbours, stageOf, type ProjectStage } from "@/lib/project-stage";
import type { Workspace } from "@/lib/projects";

/** Concept > Proposal > Brief. Shown until the first gate is signed; the database refuses a move back after that. */
export function StagePanel({ ws }: { ws: Workspace }) {
  const qc = useQueryClient();
  const projectId = ws.project.id;
  const stage = stageOf(ws.project.stage);
  const { previous, next } = stageNeighbours(stage);
  const move = useMutation({
    mutationFn: async (to: ProjectStage) => {
      const { data, error } = await supabase.from("projects").update({ stage: to }).eq("id", projectId).select("id").maybeSingle();
      if (error) throw error;
      if (!data) throw new Error("You are not permitted to change this project's stage.");
      return to;
    },
    onSuccess: async (to) => {
      await Promise.all([
        qc.invalidateQueries({ queryKey: ["project", projectId] }),
        qc.invalidateQueries({ queryKey: ["clients-projects"] }),
        qc.invalidateQueries({ queryKey: ["turnaround", projectId] }),
      ]);
      toast.success(`Project moved to ${stageName(to)}`);
    },
  });
  if (ws.gateAt("G0")) return null;
  const canMove = ws.canManage || ws.role === "management";
  const info = PROJECT_STAGES.find((s) => s.id === stage);
  return (
    <Section id="stage" title={`Stage · ${info?.name ?? "Brief"}`} hint="Concept, then Proposal, then Brief. Gates and turnaround clocks begin at Brief.">
      <div className="space-y-4 p-5">
        <p className="text-sm">{info?.blurb}</p>
        {canMove ? (
          <div className="flex flex-wrap gap-2">
            {previous ? (
              <Button variant="outline" className="min-h-11" disabled={move.isPending} onClick={() => move.mutate(previous)}>
                <ArrowLeft className="size-4" /> Back to {stageName(previous)}
              </Button>
            ) : null}
            {next ? (
              <Button className="min-h-11" disabled={move.isPending} onClick={() => move.mutate(next)}>
                {move.isPending ? <Loader2 className="size-4 animate-spin" /> : null}
                Move to {stageName(next)} <ArrowRight className="size-4" />
              </Button>
            ) : null}
          </div>
        ) : null}
        {move.error ? <p role="alert" className="bg-failed text-failed-foreground rounded-md p-3 text-sm">{errorMessage(move.error)}</p> : null}
      </div>
    </Section>
  );
}
