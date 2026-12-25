/* The counting rules from docs/plan.md. */
(function (root) {
  const WARNINGS = 3;

  const Rules = {
    WARNINGS,

    /* Counts one watched video. Returns 'warning', 'break' or null. */
    count(s, app) {
      s.counts[app] += 1;
      if (s.counts[app] <= s.limits[app]) return null;

      const firstTimeOver = s.warnings === 0 && !s.hadBreak;
      if (!firstTimeOver) {
        s.since += 1;
        if (s.since < s.gap) return null;
      }

      s.since = 0;
      if (s.warnings < WARNINGS) {
        s.warnings += 1;
        return 'warning';
      }
      s.warnings = 0;
      s.hadBreak = true;
      return 'break';
    },

    /* How many more videos over the limit until the break starts. */
    untilBreak(s) {
      return (WARNINGS - s.warnings) * s.gap + (s.gap - s.since);
    },
  };

  root.Rules = Rules;
  if (typeof module !== 'undefined') module.exports = Rules;
})(typeof window !== 'undefined' ? window : globalThis);
