import { defineTool } from "@lovable.dev/mcp-js";
import { z } from "zod";
import { supabaseForUser } from "../supabase";

export default defineTool({
  name: "list_practices",
  title: "List wellness practices",
  description:
    "Browse the Meloria catalog of wellness practices, optionally filtered by format, intensity or a text search on the title.",
  inputSchema: {
    search: z.string().trim().min(1).optional().describe("Text to match against the practice title."),
    format: z.string().trim().min(1).optional().describe("Filter by practice format."),
    intensity: z.string().trim().min(1).optional().describe("Filter by practice intensity."),
    featured_only: z.boolean().optional().describe("Only return featured practices."),
    limit: z.number().int().min(1).max(50).optional().describe("Max practices to return (default 20)."),
  },
  annotations: { readOnlyHint: true, idempotentHint: true, openWorldHint: false },
  handler: async ({ search, format, intensity, featured_only, limit }, ctx) => {
    if (!ctx.isAuthenticated()) {
      return { content: [{ type: "text", text: "Not authenticated" }], isError: true };
    }
    const supabase = supabaseForUser(ctx);
    let query = supabase
      .from("practices")
      .select(
        "id, title, description, provider, format, intensity, duration_minutes, price_credits, is_featured",
      )
      .eq("is_active", true)
      .limit(limit ?? 20);

    if (search) query = query.ilike("title", `%${search}%`);
    if (format) query = query.eq("format", format);
    if (intensity) query = query.eq("intensity", intensity);
    if (featured_only) query = query.eq("is_featured", true);

    const { data, error } = await query;
    if (error) return { content: [{ type: "text", text: error.message }], isError: true };

    return {
      content: [
        {
          type: "text",
          text: data?.length ? JSON.stringify(data, null, 2) : "No practices matched those filters.",
        },
      ],
      structuredContent: { practices: data ?? [] },
    };
  },
});
