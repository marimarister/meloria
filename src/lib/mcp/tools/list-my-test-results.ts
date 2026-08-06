import { defineTool } from "@lovable.dev/mcp-js";
import { z } from "zod";
import { supabaseForUser } from "../supabase";

export default defineTool({
  name: "list_my_test_results",
  title: "List my assessment results",
  description:
    "List the signed-in user's completed assessment results (burnout, channel perception, work preferences) with their scores, newest first.",
  inputSchema: {
    test_type: z
      .string()
      .trim()
      .min(1)
      .optional()
      .describe("Optional filter, e.g. 'burnout', 'perception' or 'preference'."),
    limit: z.number().int().min(1).max(50).optional().describe("Max results to return (default 10)."),
  },
  annotations: { readOnlyHint: true, idempotentHint: true, openWorldHint: false },
  handler: async ({ test_type, limit }, ctx) => {
    if (!ctx.isAuthenticated()) {
      return { content: [{ type: "text", text: "Not authenticated" }], isError: true };
    }
    const supabase = supabaseForUser(ctx);
    let query = supabase
      .from("test_results")
      .select("id, test_type, scores, completed_at")
      .eq("user_id", ctx.getUserId()!)
      .order("completed_at", { ascending: false })
      .limit(limit ?? 10);

    if (test_type) query = query.eq("test_type", test_type);

    const { data, error } = await query;
    if (error) return { content: [{ type: "text", text: error.message }], isError: true };

    return {
      content: [
        {
          type: "text",
          text: data?.length ? JSON.stringify(data, null, 2) : "No assessment results found.",
        },
      ],
      structuredContent: { results: data ?? [] },
    };
  },
});
