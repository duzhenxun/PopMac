import { onRequestGet as __releases___path___js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/releases/[[path]].js"
import { onRequestHead as __releases___path___js_onRequestHead } from "/Users/dds/data/ai/work/PopMac/website/functions/releases/[[path]].js"
import { onRequestOptions as __releases___path___js_onRequestOptions } from "/Users/dds/data/ai/work/PopMac/website/functions/releases/[[path]].js"

export const routes = [
    {
      routePath: "/releases/:path*",
      mountPath: "/releases",
      method: "GET",
      middlewares: [],
      modules: [__releases___path___js_onRequestGet],
    },
  {
      routePath: "/releases/:path*",
      mountPath: "/releases",
      method: "HEAD",
      middlewares: [],
      modules: [__releases___path___js_onRequestHead],
    },
  {
      routePath: "/releases/:path*",
      mountPath: "/releases",
      method: "OPTIONS",
      middlewares: [],
      modules: [__releases___path___js_onRequestOptions],
    },
  ]