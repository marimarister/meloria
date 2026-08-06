import { defineTool } from "@lovable.dev/mcp-js";
import { supabaseForUser } from "../supabase";

export default defineTool({
  name: "list_my_events",
  title: "List my wellness events",
  description:
    "List wellness events the signed-in user has been invited to, including the invitation status, soonest first.",
  inputSchema: {},
  annotations: { readOnlyHint: true, idempotentHint: true, openWorldHint: false },
  handler: async (_input, ctx) => {
    if (!ctx.isAuthenticated()) {
      return { content: [{ type: "text", text: "Not authenticated" }], isError: true };
    }
    const supabase = supabaseForUser(ctx);
    const { data, error } = await supabase
      .from("event_invitations")
      .select("id, status, created_at, events(id, title, description, event_date, location)")
      .eq("user_id", ctx.getUserId()!)
      .order("created_at", { ascending: false })
      .limit(50);

    if (error) return { content: [{ type: "text", text: error.message }], isError: true };

    return {
      content: [
        {
          type: "text",
          text: data?.length ? JSON.stringify(data, null, 2) : "No event invitations found.",
        },
      ],
      structuredContent: { invitations: data ?? [] },
    };
  },
});
