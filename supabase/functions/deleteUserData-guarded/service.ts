import {
  createServiceClient,
  ENTITY_TABLES,
  getUser,
} from "../_shared/records.ts";
import { json } from "../_shared/cors.ts";
import { removeAccount } from "../deleteUserData/service.ts";
import { createGuardedReleaseDeletionHandler } from "./handler.ts";

// This first runnable candidate is restricted to a disposable email account
// on an isolated project. A later reviewed release must add provider custody.
const protectedProjects = new Set([
  "https://shoflbdwlmvttidoolvd.supabase.co",
  "https://zpnvnsdtbtdyhvipctpa.supabase.co",
]);
const fixtureEmail = /^w09-([a-f0-9]{32})-target@example\.invalid$/;
const ownerUuid = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/;

export function createIsolatedGuardedDeletionHandler(
  readEnv: (name: string) => string | undefined,
) {
  return createGuardedReleaseDeletionHandler({
    readSettings() {
      const actualProjectUrl = readEnv("SUPABASE_URL");
      const owner = readEnv("EXECUTE_GUARDED_DELETION_OWNER_UUID") ?? "";
      return {
        enabled: readEnv("EXECUTE_GUARDED_DELETION_MODE") ===
            "isolated-email-fixture" &&
          ownerUuid.test(owner) && !!actualProjectUrl &&
          !protectedProjects.has(actualProjectUrl),
        actualProjectUrl,
        approvedProjectUrl: readEnv("EXECUTE_GUARDED_DELETION_PROJECT_URL"),
      };
    },
    async getUser(request) {
      const user = await getUser(request);
      const fixture = fixtureEmail.exec(user.email ?? "");
      if (
        user.id !== readEnv("EXECUTE_GUARDED_DELETION_OWNER_UUID") ||
        !fixture || user.app_metadata?.w09_fixture !== `${fixture[1]}:target` ||
        user.app_metadata?.provider !== "email" ||
        !Array.isArray(user.identities) || user.identities.length === 0 ||
        user.identities.some((identity) => identity.provider !== "email")
      ) {
        throw json({
          error: "Account deletion is unavailable for this account.",
        }, 403);
      }
      return user;
    },
    async isReady() {
      if ((readEnv("SUPABASE_UPLOAD_BUCKET") ?? "uploads") !== "uploads") {
        return false;
      }
      const { data, error } = await createServiceClient().rpc(
        "guarded_account_deletion_readiness",
        { p_entities: ENTITY_TABLES },
      );
      return !error && data === true;
    },
    remove: (user) =>
      removeAccount(user, { allowStripe: false, requireUploadDrain: true }),
  });
}
