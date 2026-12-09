export default {
  extends: ["stylelint-config-standard-scss"],
  rules: {
    "comment-whitespace-inside": null,
    "selector-class-pattern": "^[a-zA-Z][a-zA-Z0-9_-]*$",
    "at-rule-disallowed-list": ["import"],
  },
};
