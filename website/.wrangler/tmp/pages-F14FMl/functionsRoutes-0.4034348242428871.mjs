import { onRequestPost as __api_auth_desktop_approve_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/desktop/approve.js"
import { onRequestGet as __api_auth_desktop_poll_js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/desktop/poll.js"
import { onRequestPost as __api_auth_desktop_start_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/desktop/start.js"
import { onRequestGet as __api_auth_google_callback_js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/google/callback.js"
import { onRequestGet as __api_auth_wechat_callback_js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/wechat/callback.js"
import { onRequestPost as __api_v1_chat_completions_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/v1/chat/completions.js"
import { onRequestGet as __api_admin_overview_js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/api/admin/overview.js"
import { onRequestPost as __api_admin_overview_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/admin/overview.js"
import { onRequestGet as __api_auth_google_index_js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/google/index.js"
import { onRequestPost as __api_auth_logout_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/logout.js"
import { onRequestGet as __api_auth_me_js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/me.js"
import { onRequestGet as __api_auth_providers_js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/providers.js"
import { onRequestPost as __api_auth_send_code_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/send-code.js"
import { onRequestPost as __api_auth_verify_code_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/verify-code.js"
import { onRequestGet as __api_auth_wechat_index_js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/api/auth/wechat/index.js"
import { onRequestPost as __api_webhooks_mor_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/webhooks/mor.js"
import { onRequestPost as __api_checkout_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/checkout.js"
import { onRequestGet as __api_plans_js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/api/plans.js"
import { onRequestPost as __api_redeem_js_onRequestPost } from "/Users/dds/data/ai/work/PopMac/website/functions/api/redeem.js"
import { onRequestGet as __releases___path___js_onRequestGet } from "/Users/dds/data/ai/work/PopMac/website/functions/releases/[[path]].js"
import { onRequestHead as __releases___path___js_onRequestHead } from "/Users/dds/data/ai/work/PopMac/website/functions/releases/[[path]].js"
import { onRequestOptions as __releases___path___js_onRequestOptions } from "/Users/dds/data/ai/work/PopMac/website/functions/releases/[[path]].js"

export const routes = [
    {
      routePath: "/api/auth/desktop/approve",
      mountPath: "/api/auth/desktop",
      method: "POST",
      middlewares: [],
      modules: [__api_auth_desktop_approve_js_onRequestPost],
    },
  {
      routePath: "/api/auth/desktop/poll",
      mountPath: "/api/auth/desktop",
      method: "GET",
      middlewares: [],
      modules: [__api_auth_desktop_poll_js_onRequestGet],
    },
  {
      routePath: "/api/auth/desktop/start",
      mountPath: "/api/auth/desktop",
      method: "POST",
      middlewares: [],
      modules: [__api_auth_desktop_start_js_onRequestPost],
    },
  {
      routePath: "/api/auth/google/callback",
      mountPath: "/api/auth/google",
      method: "GET",
      middlewares: [],
      modules: [__api_auth_google_callback_js_onRequestGet],
    },
  {
      routePath: "/api/auth/wechat/callback",
      mountPath: "/api/auth/wechat",
      method: "GET",
      middlewares: [],
      modules: [__api_auth_wechat_callback_js_onRequestGet],
    },
  {
      routePath: "/api/v1/chat/completions",
      mountPath: "/api/v1/chat",
      method: "POST",
      middlewares: [],
      modules: [__api_v1_chat_completions_js_onRequestPost],
    },
  {
      routePath: "/api/admin/overview",
      mountPath: "/api/admin",
      method: "GET",
      middlewares: [],
      modules: [__api_admin_overview_js_onRequestGet],
    },
  {
      routePath: "/api/admin/overview",
      mountPath: "/api/admin",
      method: "POST",
      middlewares: [],
      modules: [__api_admin_overview_js_onRequestPost],
    },
  {
      routePath: "/api/auth/google",
      mountPath: "/api/auth/google",
      method: "GET",
      middlewares: [],
      modules: [__api_auth_google_index_js_onRequestGet],
    },
  {
      routePath: "/api/auth/logout",
      mountPath: "/api/auth",
      method: "POST",
      middlewares: [],
      modules: [__api_auth_logout_js_onRequestPost],
    },
  {
      routePath: "/api/auth/me",
      mountPath: "/api/auth",
      method: "GET",
      middlewares: [],
      modules: [__api_auth_me_js_onRequestGet],
    },
  {
      routePath: "/api/auth/providers",
      mountPath: "/api/auth",
      method: "GET",
      middlewares: [],
      modules: [__api_auth_providers_js_onRequestGet],
    },
  {
      routePath: "/api/auth/send-code",
      mountPath: "/api/auth",
      method: "POST",
      middlewares: [],
      modules: [__api_auth_send_code_js_onRequestPost],
    },
  {
      routePath: "/api/auth/verify-code",
      mountPath: "/api/auth",
      method: "POST",
      middlewares: [],
      modules: [__api_auth_verify_code_js_onRequestPost],
    },
  {
      routePath: "/api/auth/wechat",
      mountPath: "/api/auth/wechat",
      method: "GET",
      middlewares: [],
      modules: [__api_auth_wechat_index_js_onRequestGet],
    },
  {
      routePath: "/api/webhooks/mor",
      mountPath: "/api/webhooks",
      method: "POST",
      middlewares: [],
      modules: [__api_webhooks_mor_js_onRequestPost],
    },
  {
      routePath: "/api/checkout",
      mountPath: "/api",
      method: "POST",
      middlewares: [],
      modules: [__api_checkout_js_onRequestPost],
    },
  {
      routePath: "/api/plans",
      mountPath: "/api",
      method: "GET",
      middlewares: [],
      modules: [__api_plans_js_onRequestGet],
    },
  {
      routePath: "/api/redeem",
      mountPath: "/api",
      method: "POST",
      middlewares: [],
      modules: [__api_redeem_js_onRequestPost],
    },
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