import { auth, defineMcp } from "@lovable.dev/mcp-js";
import getMyProfile from "./tools/get-my-profile";
import listMyTestResults from "./tools/list-my-test-results";
import listPractices from "./tools/list-practices";
import listMyEvents from "./tools/list-my-events";

const projectRef = import.meta.env.VITE_SUPABASE_PROJECT_ID ?? "project-ref-unset";

export default defineMcp({
  name: "burnout-watch",
  title: "Burnout Watch",
  version: "0.1.0",
  instructions:
    "Tools for the Meloria workplace wellness app. Use `get_my_profile` for the signed-in user's profile, `list_my_test_results` for their burnout / channel-perception / work-preference assessment scores, `list_practices` to browse the wellness practice catalog, and `list_my_events` for their wellness event invitations. All data is scoped to the signed-in user.",
  auth: auth.oauth.issuer({
    issuer: `https://${projectRef}.supabase.co/auth/v1`,
    acceptedAudiences: "authenticated",
  }),
  tools: [getMyProfile, listMyTestResults, listPractices, listMyEvents],
});
