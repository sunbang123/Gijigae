export type LogEvent = {
  event:
    | "request_completed"
    | "request_rejected"
    | "request_failed"
    | "server_started";
  requestId?: string;
  clientId?: string;
  status?: number;
  errorCode?: string;
  catalogSchemaVersion?: number;
  elapsedMs?: number;
  port?: number;
};

export interface SafeLogger {
  write(event: LogEvent): void;
}

export class JsonConsoleLogger implements SafeLogger {
  write(event: LogEvent): void {
    console.log(JSON.stringify({ timestamp: new Date().toISOString(), ...event }));
  }
}
