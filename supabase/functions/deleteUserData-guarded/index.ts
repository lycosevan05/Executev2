import { createIsolatedGuardedDeletionHandler } from "./service.ts";

Deno.serve(createIsolatedGuardedDeletionHandler((name) => Deno.env.get(name)));
