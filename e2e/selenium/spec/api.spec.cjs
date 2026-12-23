const assert = require('node:assert/strict');

const apiBase = process.env.API_BASE_URL;
const hasApi = Boolean(apiBase);

describe('Django API smoke and access-control checks', function () {
  this.timeout(30000);

  (hasApi ? it : it.skip)('serves the OpenAPI schema over the configured API host', async function () {
    const normalized = apiBase.endsWith('/') ? apiBase : `${apiBase}/`;
    const schemaUrl = new URL('../schema/', normalized);
    const response = await fetch(schemaUrl);
    assert.equal(response.status, 200, `Schema returned HTTP ${response.status}`);
    const schema = await response.json();
    assert.ok(schema.openapi || schema.swagger, 'Response should be an OpenAPI schema');
  });

  (hasApi ? it : it.skip)('rejects unauthenticated task access', async function () {
    const normalized = apiBase.endsWith('/') ? apiBase : `${apiBase}/`;
    const response = await fetch(new URL('tasks/', normalized));
    assert.ok([401, 403].includes(response.status), `Expected 401/403, got ${response.status}`);
  });

  (hasApi ? it : it.skip)('uses HTTPS for a non-local production API', function () {
    const target = new URL(apiBase);
    if (!['localhost', '127.0.0.1'].includes(target.hostname)) assert.equal(target.protocol, 'https:');
  });
});
