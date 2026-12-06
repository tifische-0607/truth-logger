import { describe, expect, it } from "vitest";

import { canEditEngagementDetails, hasEngagementRole } from "./engagement-permissions";

describe("engagement detail permissions", () => {
  it("allows Management to edit a section otherwise limited to the engagement lead", () => {
    expect(canEditEngagementDetails(["management"], ["owner", "engagement_lead"])).toBe(true);
  });

  it("keeps existing project-role detail editors working", () => {
    expect(canEditEngagementDetails(["lead_analyst"], ["owner", "lead_analyst"])).toBe(true);
  });

  it("does not let the detail-editing rule grant a gate or approval role", () => {
    expect(hasEngagementRole(["management"], ["owner", "engagement_lead"])).toBe(false);
    expect(hasEngagementRole(["management"], ["curator"])).toBe(false);
  });

  it("refuses users without an eligible role", () => {
    expect(canEditEngagementDetails([null, "client_viewer"], ["owner", "engagement_lead"])).toBe(false);
  });
});
