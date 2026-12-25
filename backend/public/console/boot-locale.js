/**
 * The language and direction, set before the first paint.
 *
 * This runs as its own file rather than an inline script so the console can be
 * served under a content policy that allows no inline script at all: the page
 * still never flips from one language to the other in front of the person
 * looking at it.
 */
(function () {
  var locale = 'en';
  try {
    if (window.localStorage.getItem('fitclub.console.locale') === 'ar') locale = 'ar';
  } catch (error) {
    /* storage refused: English, which is the default anyway */
  }
  var root = document.documentElement;
  root.lang = locale;
  root.dir = locale === 'ar' ? 'rtl' : 'ltr';
  document.title = locale === 'ar' ? 'FIT CLUB | لوحة تحكم المنصة' : 'FIT CLUB | Platform console';
})();
