import { useState } from "react";
import { useQuery } from "@tanstack/react-query";

import { Chip, Section, Submit, useDbAction } from "@/components/engagement/ui";
import { supabase } from "@/integrations/supabase/client";
import type { Workspace } from "@/lib/projects";

const selectCls = "border-input bg-background min-h-11 rounded-md border px-3 text-sm";

type Candidate = {
  user_id: string;
  name: string | null;
  email: string | null;
  current_role: string | null;
};

export function EngagementLeadAssignment({ ws }: { ws: Workspace }) {
  const [userId, setUserId] = useState("");
  const candidates = useQuery({
    queryKey: ["engagement-lead-candidates", ws.project.id],
    queryFn: async () => {
      const { data, error } = await supabase.rpc("project_engagement_lead_candidates", {
        _project: ws.project.id,
      });
      if (error) throw error;
      return (data ?? []) as unknown as Candidate[];
    },
  });
  const assign = useDbAction(
    ws,
    async () => {
      const { error } = await supabase.rpc("project_assign_engagement_lead", {
        _project: ws.project.id,
        _user: userId,
      });
      if (error) throw error;
    },
    "Engagement lead assigned",
    () => setUserId(""),
  );
  const leads = ws.members.filter((m) => m.role === "engagement_lead");
  const leadIds = new Set(leads.map((m) => m.user_id));
  const choices = (candidates.data ?? []).filter((c) => !leadIds.has(c.user_id));

  return (
    <Section
      id="engagement-lead"
      title="FA engagement lead"
      hint="Management and existing project managers can assign an eligible active FA staff member. The assignment is recorded in the engagement log."
    >
      <div className="space-y-4">
        <div>
          <p className="text-muted-foreground mb-2 text-xs font-semibold uppercase">Current</p>
          <div className="flex flex-wrap gap-2">
            {leads.map((m) => (
              <Chip key={m.user_id}>{m.name}</Chip>
            ))}
            {!leads.length ? (
              <span className="text-muted-foreground text-sm">No engagement lead assigned.</span>
            ) : null}
          </div>
        </div>
        {candidates.error ? (
          <p role="alert" className="text-failed-foreground text-sm">
            {candidates.error instanceof Error ? candidates.error.message : "Could not load FA staff"}
          </p>
        ) : (
          <div className="flex flex-wrap items-end gap-3">
            <div className="grid min-w-56 flex-1 gap-1.5">
              <label className="text-sm font-medium" htmlFor="engagement-lead-person">
                FA staff member
              </label>
              <select
                id="engagement-lead-person"
                className={selectCls}
                value={userId}
                onChange={(e) => setUserId(e.target.value)}
                disabled={candidates.isLoading || assign.isPending}
              >
                <option value="">Choose a person</option>
                {choices.map((c) => (
                  <option key={c.user_id} value={c.user_id}>
                    {c.name || c.email}
                    {c.current_role ? ` · currently ${c.current_role.replaceAll("_", " ")}` : ""}
                  </option>
                ))}
              </select>
            </div>
            <Submit
              pending={assign.isPending}
              disabled={!userId || candidates.isLoading}
              onClick={() => assign.mutate()}
            >
              Assign engagement lead
            </Submit>
          </div>
        )}
        {!candidates.isLoading && !candidates.error && !choices.length ? (
          <p className="text-muted-foreground text-sm">
            No eligible FA staff accounts are available. Client accounts, Members, Management-only
            accounts and global Curators cannot take this project role.
          </p>
        ) : null}
      </div>
    </Section>
  );
}
