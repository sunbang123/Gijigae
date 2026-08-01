import { BearerAuthenticator } from "./auth.js";
import { AdminStretchDraftService } from "./admin_service.js";
import { CatalogIndex } from "./catalog.js";
import { readConfig } from "./config.js";
import {
  DailyCappedGateway,
  GeminiStructuredOutputGateway,
} from "./gateway.js";
import { createRoutineHttpServer } from "./http_server.js";
import { JsonConsoleLogger } from "./logger.js";
import { FixedWindowRateLimiter } from "./rate_limiter.js";
import { RoutineGenerationService } from "./service.js";

const config = readConfig();
const catalog = await CatalogIndex.load(config.catalogPath);
const geminiGateway = new GeminiStructuredOutputGateway(
  config.geminiApiKey,
  config.geminiModel,
  config.geminiTimeoutMs,
);
const gateway = config.freeTierMode
  ? new DailyCappedGateway(geminiGateway, config.freeTierDailyRequestLimit)
  : geminiGateway;
const logger = new JsonConsoleLogger();
const server = createRoutineHttpServer({
  service: new RoutineGenerationService(catalog),
  authenticator: new BearerAuthenticator(config.clientTokens),
  limiter: new FixedWindowRateLimiter(
    config.rateLimitMax,
    config.rateLimitWindowMs,
  ),
  adminDraftService: new AdminStretchDraftService(catalog, gateway),
  adminAuthenticator: new BearerAuthenticator(config.adminTokens),
  adminLimiter: new FixedWindowRateLimiter(
    config.adminRateLimitMax,
    config.adminRateLimitWindowMs,
  ),
  logger,
  catalogSchemaVersion: catalog.schemaVersion,
});

server.listen(config.port, "0.0.0.0", () => {
  logger.write({ event: "server_started", port: config.port });
});
