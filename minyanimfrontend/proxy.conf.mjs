// Dev-server proxy: /api/* is forwarded to the Rails API with the /api prefix removed.
// In Docker Compose the API is reachable as http://backend:3000 (API_PROXY_TARGET).
export default {
  '/api': {
    target: process.env.API_PROXY_TARGET ?? 'http://localhost:3000',
    changeOrigin: true,
    pathRewrite: { '^/api': '' },
  },
};
