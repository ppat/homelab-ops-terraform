const { maxLineLength } = require('@commitlint/ensure');

const validateBodyMaxLengthIgnoringDeps = (parsedCommit) => {
  const { type, scope, body } = parsedCommit
  const isDepsCommit = type === 'chore' && scope === 'deps'

  const bodyMaxLineLength = 120;

  return [
    isDepsCommit || !body || maxLineLength(body, bodyMaxLineLength),
    `commit message body line length must not exceed ${bodyMaxLineLength}`,
  ]
}

module.exports = {
  extends: ['@commitlint/config-conventional'],
  plugins: ['commitlint-plugin-function-rules'],
  rules: {
    // increase max line length for header
    'header-max-length': [2, 'always', 120],

    // disable max line length for footers
    'footer-max-line-length': [0, 'always'],

    // disable default 'body-max-line-length' rule and add custom rule for body-max-line-length
    'body-max-line-length': [0],
    'function-rules/body-max-line-length': [
      2,
      'always',
      validateBodyMaxLengthIgnoringDeps
    ],

    // specify the allowed scopes
    'scope-enum': [2, 'always',
      [
        '',
        'dev-tools',
        'github-actions',
        'release',
        'renovate',
        // modules
        'authentik-oauth2-application',
        'authentik-proxy-application',
        'garage-bucket',
        'garage-key',
        'github-repository',
        'harbor-local-registry',
        'harbor-proxy-registry',
        'litellm-mcp-server',
        'litellm-model',
        'litellm-virtual-key',
        'minio-bucket',
        'versitygw-account',
        // workspaces
        'authentik',
        'garage-homelab',
        'github',
        'harbor',
        'litellm',
        'minio-homelab',
        'minio-nas',
        'tailscale-relay',
        'versitygw-nas',
        // terraform dependencies
        'terraform-provider',
        'terraform-version'
      ]
    ],

    // don't validate case of body
    'body-case': [0, 'always']
  }
}
