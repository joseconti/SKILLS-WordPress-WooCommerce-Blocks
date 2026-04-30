---
name: gutenberg-theme-json
description: Configure and reference theme.json v3 — settings (color, typography, spacing, layout, dimensions, background, border, shadow), styles (root + elements + blocks + css), customTemplates, templateParts, fluid typography, presets, useRootPaddingAwareAlignments, appearanceTools. Use this skill whenever the user asks about "theme.json", "global styles", "color palette", "fluid font sizes", "spacing scale", "design tokens for WordPress", "preset CSS variables", "wp--preset--", "site-wide button style", or wants to override block defaults theme-wide. Triggers in English and Spanish.
version: 0.1.0
---

# theme.json — Full Reference

`theme.json` is the design-system manifest of a block theme (or a plugin that ships overrides). It declares which editor controls are available (settings) and what the default CSS looks like (styles). Version 3 is the current target.

## File header

```json
{
  "$schema": "https://schemas.wp.org/trunk/theme.json",
  "version": 3,
  "settings": { /* opt-ins */ },
  "styles":   { /* CSS-driving defaults */ },
  "customTemplates": [ /* extra templates pickable in admin */ ],
  "templateParts":   [ /* template parts the theme provides */ ],
  "patterns":        [ /* slugs of patterns to bundle from the directory */ ]
}
```

## settings — opt-ins

Each setting either turns a control on/off or provides presets that become CSS variables.

### `settings.color`

```json
{
  "settings": {
    "color": {
      "palette": [
        { "slug": "primary",   "color": "#0073aa", "name": "Primary" },
        { "slug": "secondary", "color": "#23282d", "name": "Secondary" }
      ],
      "gradients": [
        { "slug": "azure-violet", "gradient": "linear-gradient(135deg, #0073aa, #6c2ed8)", "name": "Azure to violet" }
      ],
      "duotone": [
        { "slug": "blue-white", "colors": [ "#0073aa", "#ffffff" ], "name": "Blue/White" }
      ],
      "custom":            true,
      "customGradient":    true,
      "customDuotone":     true,
      "defaultPalette":    false,
      "defaultGradients":  false,
      "defaultDuotone":    false,
      "background":        true,
      "text":              true,
      "link":              true,
      "button":            true,
      "heading":           true,
      "caption":           true
    }
  }
}
```

Each palette entry generates a CSS variable: `--wp--preset--color--primary: #0073aa`. Use it in CSS via `var(--wp--preset--color--primary)`.

### `settings.typography`

```json
{
  "settings": {
    "typography": {
      "fontFamilies": [
        {
          "slug": "system",
          "name": "System",
          "fontFamily": "-apple-system, BlinkMacSystemFont, sans-serif"
        },
        {
          "slug": "inter",
          "name": "Inter",
          "fontFamily": "Inter, sans-serif",
          "fontFace": [
            {
              "fontFamily": "Inter",
              "fontWeight": "400",
              "fontStyle": "normal",
              "src": [ "file:./assets/fonts/Inter-Regular.woff2" ]
            },
            {
              "fontFamily": "Inter",
              "fontWeight": "700",
              "fontStyle": "normal",
              "src": [ "file:./assets/fonts/Inter-Bold.woff2" ]
            }
          ]
        }
      ],
      "fontSizes": [
        { "slug": "small",  "size": "13px", "name": "S",
          "fluid": { "min": "12px", "max": "14px" } },
        { "slug": "medium", "size": "16px", "name": "M",
          "fluid": { "min": "14px", "max": "18px" } },
        { "slug": "large",  "size": "24px", "name": "L",
          "fluid": { "min": "20px", "max": "28px" } },
        { "slug": "x-large","size": "36px", "name": "XL",
          "fluid": { "min": "28px", "max": "44px" } }
      ],
      "fluid": {
        "minViewportWidth": "320px",
        "maxViewportWidth": "1600px"
      },
      "customFontSize":  true,
      "fontStyle":       true,
      "fontWeight":      true,
      "letterSpacing":   true,
      "lineHeight":      true,
      "textAlign":       true,
      "textColumns":     true,
      "textDecoration":  true,
      "textTransform":   true,
      "writingMode":     true,
      "dropCap":         true
    }
  }
}
```

Fluid typography: setting `fluid: true` (or per-size with `min`/`max`) emits `clamp()` values that scale between viewport widths.

### `settings.spacing`

```json
{
  "settings": {
    "spacing": {
      "spacingScale": {
        "operator":   "*",
        "increment":  1.5,
        "steps":      7,
        "mediumStep": 1.5,
        "unit":       "rem"
      },
      "spacingSizes": [
        { "slug": "20", "size": "0.5rem", "name": "1" },
        { "slug": "30", "size": "1rem",   "name": "2" },
        { "slug": "40", "size": "1.5rem", "name": "3" },
        { "slug": "50", "size": "2.5rem", "name": "4" }
      ],
      "units":             [ "px", "em", "rem", "vh", "vw", "%" ],
      "blockGap":          true,
      "customSpacingSize": true,
      "padding":           true,
      "margin":            true
    }
  }
}
```

Use either `spacingScale` (auto-generates) or `spacingSizes` (manual). If both are set, `spacingSizes` wins.

### `settings.layout`

```json
{
  "settings": {
    "layout": {
      "contentSize":              "720px",
      "wideSize":                 "1200px",
      "allowEditing":             true,
      "allowCustomContentAndWideSize": true
    }
  }
}
```

### `settings.dimensions` / `background` / `border` / `shadow`

```json
{
  "settings": {
    "dimensions": {
      "aspectRatio":       true,
      "minHeight":         true,
      "defaultAspectRatios": true,
      "aspectRatios": [
        { "slug": "square",     "ratio": "1",    "name": "Square" },
        { "slug": "wide-21-9",  "ratio": "21/9", "name": "21:9" }
      ]
    },
    "background": {
      "backgroundImage":      true,
      "backgroundSize":       true,
      "backgroundRepeat":     true,
      "backgroundPosition":   true,
      "backgroundAttachment": true
    },
    "border": {
      "color":  true,
      "radius": true,
      "style":  true,
      "width":  true
    },
    "shadow": {
      "defaultPresets": true,
      "presets": [
        { "slug": "soft", "shadow": "0 2px 4px rgba(0,0,0,0.1)", "name": "Soft" }
      ]
    }
  }
}
```

### `settings.useRootPaddingAwareAlignments`

```json
{ "settings": { "useRootPaddingAwareAlignments": true } }
```

Applies the theme's `padding` to the `body` and lets `align: full` blocks extend to the viewport edges while everything else respects content/wide sizes.

### `settings.appearanceTools`

```json
{ "settings": { "appearanceTools": true } }
```

A megaswitch that enables border, color custom, link color, padding, margin, blockGap, lineHeight, and several others in one go. Useful for a quick start; refine with explicit settings as needed.

### `settings.blocks` (per-block overrides)

```json
{
  "settings": {
    "blocks": {
      "core/paragraph": {
        "color":      { "palette": [ { "slug": "alert", "color": "#cc0000", "name": "Alert red" } ] },
        "typography": { "customFontSize": false }
      },
      "core/heading": {
        "typography": {
          "fontSizes": [
            { "slug": "xxl", "size": "48px", "name": "XXL" }
          ]
        }
      }
    }
  }
}
```

## styles — what actually renders as CSS

`styles` (top-level) targets the `body`. `styles.elements` targets HTML elements. `styles.blocks` targets specific blocks.

```json
{
  "styles": {
    "color":      { "background": "var(--wp--preset--color--base)", "text": "var(--wp--preset--color--contrast)" },
    "typography": {
      "fontFamily": "var(--wp--preset--font-family--inter)",
      "fontSize":   "var(--wp--preset--font-size--medium)",
      "lineHeight": "1.6"
    },
    "spacing": {
      "padding":   {
        "top":    "var(--wp--preset--spacing--40)",
        "right":  "var(--wp--preset--spacing--30)",
        "bottom": "var(--wp--preset--spacing--40)",
        "left":   "var(--wp--preset--spacing--30)"
      },
      "blockGap": "1.5rem"
    },
    "elements": {
      "h1":     { "typography": { "fontSize": "clamp(2rem, 4vw, 3rem)" } },
      "h2":     { "typography": { "fontSize": "clamp(1.5rem, 3vw, 2.25rem)" } },
      "link": {
        "color": { "text": "var(--wp--preset--color--primary)" },
        ":hover": { "typography": { "textDecoration": "underline" } }
      },
      "button": {
        "color": {
          "background": "var(--wp--preset--color--primary)",
          "text":       "var(--wp--preset--color--base)"
        },
        ":hover": { "color": { "background": "var(--wp--preset--color--secondary)" } }
      },
      "caption":  { "typography": { "fontSize": "var(--wp--preset--font-size--small)" } },
      "cite":     { "typography": { "fontStyle":  "italic" } }
    },
    "blocks": {
      "core/paragraph": { "typography": { "lineHeight": "1.7" } },
      "core/quote": {
        "border":  { "left": { "color": "var(--wp--preset--color--primary)", "width": "4px" } },
        "spacing": { "padding": { "left": "1.5rem" } }
      }
    },
    "css": ".has-custom-shadow { filter: drop-shadow(0 4px 12px rgba(0,0,0,0.15)); }"
  }
}
```

`styles.css` accepts plain CSS. Inside a block-scoped `css`, use `&` to refer to the block selector.

## Pseudo selectors

`elements.button` and `elements.link` accept `:hover`, `:focus`, `:active`, `:visited` keys with the same shape as the parent.

## Bringing it all together — minimal but useful

```json
{
  "$schema": "https://schemas.wp.org/trunk/theme.json",
  "version": 3,
  "settings": {
    "appearanceTools": true,
    "useRootPaddingAwareAlignments": true,
    "color": {
      "palette": [
        { "slug": "base",     "color": "#ffffff", "name": "Base" },
        { "slug": "contrast", "color": "#111111", "name": "Contrast" },
        { "slug": "primary",  "color": "#0073aa", "name": "Primary" }
      ]
    },
    "layout": { "contentSize": "720px", "wideSize": "1200px" },
    "spacing": {
      "spacingScale": { "operator": "*", "increment": 1.5, "steps": 7, "mediumStep": 1.5, "unit": "rem" }
    },
    "typography": {
      "fluid": true,
      "fontSizes": [
        { "slug": "small",   "size": "0.875rem" },
        { "slug": "medium",  "size": "1rem" },
        { "slug": "large",   "size": "1.5rem" },
        { "slug": "x-large", "size": "2.25rem" }
      ]
    }
  },
  "styles": {
    "color":      { "background": "var(--wp--preset--color--base)", "text": "var(--wp--preset--color--contrast)" },
    "typography": { "fontSize": "var(--wp--preset--font-size--medium)", "lineHeight": "1.6" },
    "spacing":    { "padding": { "top": "2rem", "right": "1.5rem", "bottom": "2rem", "left": "1.5rem" }, "blockGap": "1.5rem" },
    "elements": {
      "link":   { "color": { "text": "var(--wp--preset--color--primary)" } },
      "button": { "color": { "background": "var(--wp--preset--color--primary)", "text": "var(--wp--preset--color--base)" } }
    }
  }
}
```

## customTemplates and templateParts

```json
{
  "customTemplates": [
    { "name": "page-landing", "title": "Landing page", "postTypes": [ "page" ] },
    { "name": "single-product", "title": "Single product", "postTypes": [ "product" ] }
  ],
  "templateParts": [
    { "name": "header",    "title": "Header",    "area": "header" },
    { "name": "footer",    "title": "Footer",    "area": "footer" },
    { "name": "promo-bar", "title": "Promo bar", "area": "uncategorized" }
  ]
}
```

Template parts live in the theme's `parts/` folder; templates in `templates/`.

## Plugin-side overrides

Plugins can ship a `theme.json` too — placed at the root (or under a `theme/` folder), then registered via `wp_get_global_settings()`/`wp_get_global_styles()` (or simply by loading the theme as additional in `init`). For most cases, the plugin sets `settings.blocks.<your-namespace>/<block>` from the block's own `block.json` `selectors` and `supports` and lets the theme's `theme.json` win for everything else.

## Common mistakes

- Setting `settings.layout.contentSize` to a number → must be a CSS length string with units.
- Adding fonts in `fontFamilies` but not loading them → declare `fontFace` so WordPress emits `@font-face`.
- Using preset values in CSS as `--wp--preset--color--primary` (missing `var()`) → preset is a CSS variable, must be wrapped in `var()`.
- Disabling default palette without providing one → editor's color UI becomes empty.
- Defining `styles.elements.h1.typography.fontSize` without enabling `settings.typography.customFontSize` → the value still works, but users can't override it.
- Mismatched `version`: using `version: 2` features in a `version: 3` file (or vice versa) → silent fall-throughs. Stick to version 3 and check the schema.
