--- Sample-only filter: draws the link card that a chat app would build from
--- the Open Graph and Twitter tags in the head of a rendered deck.
--- It reads the deck HTML written by an earlier render of the project, so the
--- deck pages must come first in `project.render`.

local function unescape(value)
  return (value:gsub('&quot;', '"'):gsub('&#39;', "'"):gsub('&lt;', '<'):gsub('&gt;', '>'):gsub('&amp;', '&'))
end

local function escape(value)
  return (value:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'):gsub('"', '&quot;'))
end

local function read_tags(path)
  local handle = assert(io.open(path, 'r'), 'link-card: cannot read ' .. path .. '; render the deck first')
  local html = handle:read('a')
  handle:close()
  local head = html:match('<head>(.-)</head>') or html
  local tags = {}
  for attributes in head:gmatch('<meta%s+([^>]-)/?>') do
    local key = attributes:match('property="([^"]*)"') or attributes:match('name="([^"]*)"')
    local content = attributes:match('content="([^"]*)"')
    if key and content and (key:match('^og:') or key:match('^twitter:')) and not tags[key] then
      tags[key] = unescape(content)
    end
  end
  return tags
end

local CHECKED = { 'og:title', 'og:description', 'og:image', 'og:url', 'og:type', 'twitter:card', 'twitter:site', 'twitter:creator' }

function Pandoc(doc)
  local deck = pandoc.utils.stringify(doc.meta.deck)
  local link = pandoc.utils.stringify(doc.meta.link)
  local base = pandoc.utils.stringify(doc.meta['image-base'])
  -- A project render moves the outputs into the output directory only once
  -- every file has rendered, so the deck is still beside its source here.
  local tags = read_tags(pandoc.path.join({ quarto.project.directory, deck }))

  local out = {}
  local function add(line) out[#out + 1] = line end

  add('<div id="link-card" class="lc-wrap">')
  add('<div class="lc-card">')
  if tags['og:title'] then
    if tags['og:image'] then
      -- The deck names its image by absolute URL; the sample serves it from disk.
      local src = tags['og:image']
      if src:sub(1, #base) == base then src = src:sub(#base + 1) end
      add('<img class="lc-image" src="' .. escape(src) .. '" alt="' .. escape(tags['og:image:alt'] or '') .. '">')
    end
    add('<div class="lc-body">')
    if tags['og:url'] then
      add('<div class="lc-host">' .. escape((tags['og:url']:gsub('^https?://', ''):gsub('/.*$', ''))) .. '</div>')
    end
    add('<div class="lc-title">' .. escape(tags['og:title']) .. '</div>')
    if tags['og:description'] then
      add('<div class="lc-desc">' .. escape(tags['og:description']) .. '</div>')
    end
    if tags['twitter:site'] or tags['twitter:creator'] then
      local parts = {}
      if tags['twitter:site'] then parts[#parts + 1] = 'Published by ' .. escape(tags['twitter:site']) end
      if tags['twitter:creator'] then parts[#parts + 1] = 'by ' .. escape(tags['twitter:creator']) end
      add('<div class="lc-attr">' .. table.concat(parts, ', ') .. '</div>')
    end
    add('</div>')
  else
    add('<div class="lc-body lc-bare">')
    add('<div class="lc-url">' .. escape(link) .. '</div>')
    add('<div class="lc-desc">No Open Graph tags in the head, so the link shows as plain text.</div>')
    add('</div>')
  end
  add('</div>')

  add('<ul class="lc-tags">')
  for _, key in ipairs(CHECKED) do
    local state = tags[key] and 'set' or 'missing'
    add('<li class="lc-' .. state .. '"><code>' .. key .. '</code> ' .. state .. '</li>')
  end
  add('</ul>')
  add('</div>')

  doc.blocks:insert(pandoc.RawBlock('html', table.concat(out, '\n')))
  return doc
end
