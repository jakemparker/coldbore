declare const __APP_VERSION__: string
declare const __APP_COMMIT__: string
declare const __APP_BRANCH__: string

export const APP_VERSION = __APP_VERSION__
export const APP_COMMIT = __APP_COMMIT__
export const APP_BRANCH = __APP_BRANCH__
/** True on Vercel preview builds of feature/fix/release branches. */
export const IS_PREVIEW = !!APP_BRANCH && APP_BRANCH !== 'main' && APP_BRANCH !== 'HEAD'
