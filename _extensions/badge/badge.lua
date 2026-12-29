--- @module "badge"
--- @license MIT
--- @copyright 2026 Mickaël Canouil
--- @author Mickaël Canouil

--- Extension name constant
local EXTENSION_NAME = 'badge'

--- Load modules
local str = require(quarto.utils.resolve_path('_vendor/quarto-lua-modules/string.lua'):gsub('%.lua$', ''))
local meta_mod = require(quarto.utils.resolve_path('_vendor/quarto-lua-modules/metadata.lua'):gsub('%.lua$', ''))
local pdoc = require(quarto.utils.resolve_path('_vendor/quarto-lua-modules/pandoc-helpers.lua'):gsub('%.lua$', ''))
local log = require(quarto.utils.resolve_path('_vendor/quarto-lua-modules/logging.lua'):gsub('%.lua$', ''))
local colour_mod = require(quarto.utils.resolve_path('_vendor/quarto-lua-modules/colour.lua'):gsub('%.lua$', ''))
local schema = require(quarto.utils.resolve_path('_vendor/quarto-wizard/schema.lua'):gsub('%.lua$', ''))
local check = require(quarto.utils.resolve_path('_vendor/quarto-lua-modules/schema-check.lua'):gsub('%.lua$', ''))

--- The schema check, built once and reused by every shortcode call. It reads
--- `_schema.yml` on the way in, checks the document configuration once, and
--- checks each call against the entry that describes it.
---
--- The validator is injected rather than required by the check module, so the
--- two vendored sources stay independent of where the other was placed.
---
--- The extension contributes a shortcode and no filter, so the check runs from
--- the shortcode handler. `check.shortcode` reads the options on the first call
--- and keeps the handler idle when `enabled` is `false`.
---
--- A schema that cannot be read is reported by the module as an error and the
--- render carries on: a configuration file must not stop a document.
local checker = check.new(schema, EXTENSION_NAME)

--- Per-render cache of warned unknown badge keys.
--- Prevents repeated warnings for the same key in one document.
--- @type table<string, boolean>
local warned_unknown_keys = {}

--- Per-render cache of warned invalid colour values.
--- @type table<string, boolean>
local warned_invalid_colours = {}

--- Per-render cache of warned invalid URLs.
--- @type table<string, boolean>
local warned_invalid_urls = {}

--- Allowed link target values per the HTML specification.
--- @type table<string, boolean>
local ALLOWED_TARGETS = {
  ['_self'] = true,
  ['_blank'] = true,
  ['_parent'] = true,
  ['_top'] = true
}

--- Check whether a value looks like a syntactically plausible URL.
--- Accepts absolute URLs (`scheme://...`), root-relative (`/...`), hash (`#...`),
--- mailto/tel schemes, and relative paths. Rejects whitespace and obvious
--- control characters.
--- @param url string The URL to validate
--- @return boolean True when the URL is plausibly well-formed
local function is_plausible_url(url)
  if str.is_empty(url) then return false end
  if url:find('%s') then return false end
  if url:find('[%c]') then return false end
  if url:match('^https?://') then return true end
  if url:match('^mailto:') then return true end
  if url:match('^tel:') then return true end
  if url:match('^ftp://') then return true end
  if url:match('^/') then return true end
  if url:match('^#') then return true end
  if url:match('^%?') then return true end
  if url:match('^[%w%._/%-]+$') then return true end
  return false
end

--- Check whether a colour value is acceptable for CSS background-color.
--- Accepts CSS named colours, hex (3/4/6/8), and the functional rgb/rgba/hsl/hsla/hwb/lab/lch/oklab/oklch/color forms.
--- @param value string The colour to validate
--- @return boolean True when the colour is recognised
local function is_valid_colour(value)
  if str.is_empty(value) then return false end
  local lowered = value:lower():match('^%s*(.-)%s*$')
  if lowered == 'transparent' or lowered == 'currentcolor' or lowered == 'inherit' then
    return true
  end
  if colour_mod.is_named_colour(lowered) then return true end
  if lowered:match('^#%x%x%x%x?%x?%x?%x?%x?$') and (#lowered == 4 or #lowered == 5 or #lowered == 7 or #lowered == 9) then
    return true
  end
  if lowered:match('^rgba?%(.-%)$') then return true end
  if lowered:match('^hsla?%(.-%)$') then return true end
  if lowered:match('^hwb%(.-%)$') then return true end
  if lowered:match('^lab%(.-%)$') then return true end
  if lowered:match('^lch%(.-%)$') then return true end
  if lowered:match('^oklab%(.-%)$') then return true end
  if lowered:match('^oklch%(.-%)$') then return true end
  if lowered:match('^color%(.-%)$') then return true end
  return false
end

--- Load base badge configurations from document metadata.
---
--- An extension's options live at `extensions.<name>.<option>`, so the badges
--- are read from `extensions.badge.badges`. The option is not named after its
--- own extension, which would read as `extensions.badge.badge`.
--- @param meta table Document metadata
--- @return table|nil Array of base badge configurations
local function load_base_badges(meta)
  local scoped = meta_mod.get_extension_config(meta, EXTENSION_NAME)
  return scoped and scoped['badges'] or nil
end

--- Merge document-level badge overrides into base configurations.
--- Overrides are matched by `key`; existing fields are replaced and new keys
--- are appended. They are read from `extensions.badge.overrides`, beside the
--- badges they override.
--- @param base table|nil Array of base badge configurations
--- @param meta table Document metadata
--- @return table Array of effective badge configurations
local function apply_overrides(base, meta)
  local result = {}
  if base then
    for _, entry in ipairs(base) do
      table.insert(result, entry)
    end
  end

  local scoped = meta_mod.get_extension_config(meta, EXTENSION_NAME)
  local overrides = scoped and scoped['overrides']
  if not overrides then return result end

  for _, override in ipairs(overrides) do
    local override_key = str.stringify(override['key'])
    if not str.is_empty(override_key) then
      local replaced = false
      for index, entry in ipairs(result) do
        if str.stringify(entry['key']) == override_key then
          result[index] = override
          replaced = true
          break
        end
      end
      if not replaced then
        table.insert(result, override)
      end
    end
  end

  return result
end

--- Find the badge configuration matching the requested key.
--- @param badge_configs table Array of badge configurations
--- @param badge_key string Requested badge key
--- @return table|nil Matching configuration
local function find_badge_config(badge_configs, badge_key)
  for _, badge_config in ipairs(badge_configs) do
    if str.stringify(badge_config['key']) == badge_key then
      return badge_config
    end
  end
  return nil
end

--- Substitute the `{{value}}` placeholder in a URL template.
--- @param template string URL template
--- @param value string Raw badge value
--- @return string URL with the placeholder replaced
local function substitute_value(template, value)
  if not template:find('{{value}}', 1, true) then
    return template
  end
  --- Escape pattern replacement specials so % in the value is not treated
  --- as a back-reference by gsub.
  local replacement = value:gsub('%%', '%%%%')
  local replaced = template:gsub('{{value}}', replacement)
  return replaced
end

--- Build the badge as native Pandoc inlines.
--- Pandoc escapes the text and the attributes, and removes a native link from
--- the table of contents entry of a heading, which it cannot do for raw HTML.
--- @param badge_config table Resolved badge configuration
--- @param badge_value string Raw badge value to display
--- @return pandoc.Span Badge element
local function build_badge(badge_config, badge_value)
  --- @type string Optional CSS class list from configuration
  local css_class = ''
  if not str.is_empty(badge_config['class']) then
    css_class = str.stringify(badge_config['class'])
  end

  --- @type pandoc.Inlines Badge body: optional Bootstrap icon, then the value
  local content = pandoc.Inlines({})
  if not str.is_empty(badge_config['icon']) then
    local icon_name = str.stringify(badge_config['icon'])
    content:insert(pandoc.RawInline(
      'html',
      '<i class="bi bi-' .. str.escape_attribute(icon_name) .. '" aria-hidden="true"></i>'
    ))
    content:insert(pandoc.Space())
  end
  content:insert(pandoc.Str(badge_value))

  -- Optional href: wrap the content in a link.
  if not str.is_empty(badge_config['href']) then
    local href_template = str.stringify(badge_config['href'])
    local resolved_href = substitute_value(href_template, badge_value)
    if not is_plausible_url(resolved_href) then
      if not warned_invalid_urls[resolved_href] then
        log.log_warning(
          EXTENSION_NAME,
          'Ignoring malformed href "' .. resolved_href ..
          '" for badge key "' .. str.stringify(badge_config['key']) .. '".'
        )
        warned_invalid_urls[resolved_href] = true
      end
    else
      --- @type table<integer, table> Name and value pairs, to keep the order stable
      local link_attributes = {}

      if not str.is_empty(badge_config['target']) then
        local target_value = str.stringify(badge_config['target'])
        if ALLOWED_TARGETS[target_value] then
          link_attributes[#link_attributes + 1] = {'target', target_value}
          if target_value == '_blank' then
            link_attributes[#link_attributes + 1] = {'rel', 'noopener noreferrer'}
          end
        else
          log.log_warning(
            EXTENSION_NAME,
            'Ignoring unsupported target "' .. target_value ..
            '" for badge key "' .. str.stringify(badge_config['key']) ..
            '". Allowed: _self, _blank, _parent, _top.'
          )
        end
      end

      content = pandoc.Inlines({
        pandoc.Link(content, resolved_href, '', pandoc.Attr('', {'quarto-badge-href'}, link_attributes))
      })
    end
  end

  -- Optional inline background-colour style.
  --- @type table<integer, table> Name and value pairs, to keep the order stable
  local badge_attributes = {}
  local colour_value = badge_config['colour'] or badge_config['color']
  if not str.is_empty(colour_value) then
    local colour_string = str.stringify(colour_value)
    if is_valid_colour(colour_string) then
      badge_attributes[#badge_attributes + 1] = {'style', 'background-color: ' .. colour_string .. ';'}
    else
      if not warned_invalid_colours[colour_string] then
        log.log_warning(
          EXTENSION_NAME,
          'Ignoring invalid colour "' .. colour_string ..
          '" for badge key "' .. str.stringify(badge_config['key']) ..
          '". Expected a CSS named colour, hex, rgb/rgba, hsl/hsla, or hwb value.'
        )
        warned_invalid_colours[colour_string] = true
      end
    end
  end

  -- Bootstrap gives `.badge` white text and no background, so a badge with
  -- no class and no colour gets the page colours in reverse from `badge.css`.
  -- The `text-bg-*` classes are not used, because some themes compile them
  -- with white text on a light grey.
  if css_class == '' and #badge_attributes == 0 then
    css_class = 'quarto-badge-default'
  end

  -- Optional title tooltip.
  if not str.is_empty(badge_config['title']) then
    local title_value = str.stringify(badge_config['title'])
    badge_attributes[#badge_attributes + 1] = {'title', substitute_value(title_value, badge_value)}
  end

  local classes = pandoc.List({'badge', 'rounded-pill', 'quarto-badge'})
  for class in css_class:gmatch('%S+') do
    classes:insert(class)
  end

  return pandoc.Span(content, pandoc.Attr('', classes, badge_attributes))
end

--- Badge shortcode handler.
--- Generates styled badge elements from document metadata configuration.
--- Badges are defined in document metadata with key, class, colour, icon,
--- href, target, and title properties.
---
--- @param args table Array of positional arguments (badge key and value)
--- @param kwargs table Table of named keyword arguments, read only by the schema check
--- @param meta table Document metadata containing badge definitions
--- @return pandoc.Span|pandoc.RawInline Badge element, or an empty raw inline for non-HTML formats and warning paths
--- @usage {{< badge key value >}}
local function badge(args, kwargs, meta)
  local call_ok = checker:call('badge', args, kwargs)

  if not quarto.doc.is_format('html') then
    return pandoc.RawInline('html', '')
  end

  checker:options(meta)

  quarto.doc.add_html_dependency({
    name = EXTENSION_NAME,
    stylesheets = {'badge.css'}
  })

  --- @type string Requested badge key
  local badge_key = #args > 0 and str.stringify(args[1]) or ''
  --- @type string Badge value to display
  local badge_value = #args > 1 and str.stringify(args[2]) or ''

  if str.is_empty(badge_key) then
    if call_ok then
      log.log_warning(EXTENSION_NAME, 'Badge shortcode requires a key as the first argument.')
    end
    return pandoc.RawInline('html', '')
  end

  local base_badges = load_base_badges(meta)
  local badge_configs = apply_overrides(base_badges, meta)

  if pdoc.is_object_empty(badge_configs) then
    log.log_warning(
      EXTENSION_NAME,
      'No badge configuration found. Define badges under "extensions.badge.badges" in document or project metadata.'
    )
    return pandoc.RawInline('html', '')
  end

  local match = find_badge_config(badge_configs, badge_key)
  if match == nil then
    if not warned_unknown_keys[badge_key] then
      log.log_warning(
        EXTENSION_NAME,
        'No badge configuration matches key "' .. badge_key ..
        '". Add an entry with this key under "extensions.badge.badges".'
      )
      warned_unknown_keys[badge_key] = true
    end
    return pandoc.RawInline('html', '')
  end

  return build_badge(match, badge_value)
end

--- Module export table.
--- Defines the shortcode available to Quarto for processing.
--- @type table<string, function>
return {
  ['badge'] = check.shortcode(checker, badge)
}
