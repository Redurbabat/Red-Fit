// Alias for scripts/red-ui/hauptseiten.mjs (the one RED UI --vorher module).
// Kept so both paths that appear in reports work; there is only one
// implementation, so the two can no longer drift apart.
//
//   node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs \
//     --url http://localhost:5173/ --aus .red-loop-anhang/hauptseiten \
//     --vorher scripts/red-ui-hauptseiten.mjs --fenster 320x640@2,390x844@2
export { default, varianten } from "./red-ui/hauptseiten.mjs";
