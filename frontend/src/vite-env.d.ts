/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_SERVER_URL?: string;
  readonly VITE_SITE_URL?: string;
  readonly VITE_GITHUB_APP_ID?: string;
  readonly VITE_GOOGLE_APP_ID?: string;
  readonly VITE_G_TRACKING_ID?: string;
  readonly VITE_UA_TRACKING_ID?: string;
}

interface ImportMeta {
  readonly env: ImportMetaEnv;
}
