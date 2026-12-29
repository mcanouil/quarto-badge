#!/usr/bin/env bash
# Render the fixture and check that a badge in a heading keeps the table of
# contents entry of that heading as one link.
set -euo pipefail

cd "$(dirname "$0")"
rsync -a --delete ../_extensions/ _extensions/
log="$(quarto render _toc-fixture.qmd 2>&1)" || {
	printf '%s\n' "${log}" >&2
	exit 1
}

fail=0

expect() {
	local text="$1" wanted="$2" message="$3"
	if ! grep -qF -- "${wanted}" <<<"${text}"; then
		echo "FAIL: ${message}" >&2
		fail=1
	fi
}

reject() {
	local text="$1" unwanted="$2" message="$3"
	if grep -qF -- "${unwanted}" <<<"${text}"; then
		echo "FAIL: ${message}" >&2
		fail=1
	fi
}

expect "${log}" 'Ignoring malformed href "not a url"' 'no warning for the malformed href.'

for page in _toc-fixture.html _toc-fixture-slides.html; do
	toc="$(sed -n '/role="doc-toc"/,/<\/nav>/p' "${page}")"
	body="$(sed '/role="doc-toc"/,/<\/nav>/d' "${page}")"

	expect "${toc}" 'Linked heading</a></li>' "${page}: the linked badge splits its entry."
	expect "${toc}" 'a &lt;b&gt; &amp; "c"</span></a></li>' "${page}: the plain badge splits its entry."
	expect "${toc}" 'Malformed heading</a></li>' "${page}: the malformed badge splits its entry."
	reject "${toc}" 'quarto-badge-href' "${page}: the table of contents has the link of a badge."

	expect "${body}" 'href="https://example.com/?a=1&amp;v=1.0"' "${page}: the link of the badge is wrong."
	expect "${body}" 'class="quarto-badge-href"' "${page}: the link has no class."
	expect "${body}" 'target="_blank" rel="noopener noreferrer"' "${page}: the target and rel of the link are wrong."
	expect "${body}" 'background-color: springgreen' "${page}: the badge has no colour."
	expect "${body}" 'class="bi bi-tag"' "${page}: the badge has no icon."
	expect "${body}" 'a &lt;b&gt; &amp; "c"</span>' "${page}: the value is not escaped once."
	expect "${body}" 'title="About a <b> &amp; &quot;c&quot;"' "${page}: the title is not escaped once."
	reject "${body}" '&amp;amp;' "${page}: a value is escaped twice."
	reject "${body}" 'not a url' "${page}: the malformed href is in the page."
done

if [[ "${fail}" -eq 0 ]]; then
	echo "OK: the table of contents links work."
fi
exit "${fail}"
