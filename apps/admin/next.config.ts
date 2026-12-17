import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Every page here is behind sign-in and shows per-user data (RLS), so pages
  // render on each request. Cache Components (static shells) is left off.
  cacheComponents: false,
  poweredByHeader: false,
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
