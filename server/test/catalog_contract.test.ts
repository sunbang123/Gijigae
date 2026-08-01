import assert from "node:assert/strict";
import { test } from "node:test";

import { loadTestCatalog } from "./helpers.js";

test("consumer catalog contains the expected 24 unique local exercises", async () => {
  const catalog = await loadTestCatalog();

  assert.equal(catalog.exercises.length, 24);
  assert.equal(catalog.byId.size, catalog.exercises.length);
});
