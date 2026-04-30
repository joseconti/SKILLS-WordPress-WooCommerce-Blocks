#!/usr/bin/env bash
# scaffold-block.sh — generate a WordPress Gutenberg block project skeleton.
#
# Usage:
#   bash scaffold-block.sh \
#       --plugin-slug my-plugin \
#       --block-slug hero \
#       --type [static|dynamic] \
#       --interactivity [yes|no] \
#       --output ./my-plugin
#
# Run with --help for full options.

set -euo pipefail

PLUGIN_SLUG=""
BLOCK_SLUG=""
TYPE="static"
INTERACTIVITY="no"
OUTPUT=""
PLUGIN_TITLE=""
BLOCK_TITLE=""
NAMESPACE=""

print_help() {
    cat <<'EOF'
scaffold-block.sh — scaffold a Gutenberg block plugin

Required:
  --plugin-slug <slug>    Plugin slug (kebab-case). Used as folder name + textdomain.
  --block-slug  <slug>    Block slug (kebab-case). The block name will be
                          <plugin-slug>/<block-slug>.

Optional:
  --type [static|dynamic] Default: static.
                          dynamic generates render.php and skips save.jsx.
  --interactivity [yes|no] Default: no.
                          yes adds viewScriptModule, view.module.js, and the
                          supports.interactivity flag in block.json.
  --output <dir>          Where to create the plugin. Default: ./<plugin-slug>
  --plugin-title <text>   Human-readable plugin name. Default: title-cased slug.
  --block-title <text>    Human-readable block name. Default: title-cased slug.
  --namespace <name>      PHP namespace for the bootstrap. Default: PascalCase slug.
  --help                  Show this message.

Examples:
  bash scaffold-block.sh --plugin-slug acme-blocks --block-slug hero
  bash scaffold-block.sh --plugin-slug acme-blocks --block-slug ticker --type dynamic --interactivity yes
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --plugin-slug)   PLUGIN_SLUG="$2"; shift 2;;
        --block-slug)    BLOCK_SLUG="$2"; shift 2;;
        --type)          TYPE="$2"; shift 2;;
        --interactivity) INTERACTIVITY="$2"; shift 2;;
        --output)        OUTPUT="$2"; shift 2;;
        --plugin-title)  PLUGIN_TITLE="$2"; shift 2;;
        --block-title)   BLOCK_TITLE="$2"; shift 2;;
        --namespace)     NAMESPACE="$2"; shift 2;;
        --help|-h)       print_help; exit 0;;
        *) echo "Unknown option: $1" >&2; print_help; exit 1;;
    esac
done

if [[ -z "$PLUGIN_SLUG" || -z "$BLOCK_SLUG" ]]; then
    echo "ERROR: --plugin-slug and --block-slug are required" >&2
    print_help
    exit 1
fi

if [[ "$TYPE" != "static" && "$TYPE" != "dynamic" ]]; then
    echo "ERROR: --type must be 'static' or 'dynamic'" >&2
    exit 1
fi

if [[ "$INTERACTIVITY" != "yes" && "$INTERACTIVITY" != "no" ]]; then
    echo "ERROR: --interactivity must be 'yes' or 'no'" >&2
    exit 1
fi

OUTPUT="${OUTPUT:-./$PLUGIN_SLUG}"

# Defaults derived from slugs.
title_case() {
    echo "$1" | awk -F- '{
        for (i=1; i<=NF; i++) {
            $i = toupper(substr($i,1,1)) substr($i,2)
        }
        print $0
    }' OFS=' '
}

pascal_case() {
    echo "$1" | awk -F- '{
        for (i=1; i<=NF; i++) {
            $i = toupper(substr($i,1,1)) substr($i,2)
        }
        print $0
    }' OFS=''
}

PLUGIN_TITLE="${PLUGIN_TITLE:-$(title_case "$PLUGIN_SLUG")}"
BLOCK_TITLE="${BLOCK_TITLE:-$(title_case "$BLOCK_SLUG")}"
NAMESPACE="${NAMESPACE:-$(pascal_case "$PLUGIN_SLUG")}"

mkdir -p "$OUTPUT/src/$BLOCK_SLUG"

# ---------- plugin.php ----------
cat > "$OUTPUT/${PLUGIN_SLUG}.php" <<EOF
<?php
/**
 * Plugin Name:       ${PLUGIN_TITLE}
 * Description:       Gutenberg blocks for WordPress.
 * Version:           0.1.0
 * Requires at least: 6.7
 * Requires PHP:      7.4
 * Author:
 * License:           GPL-2.0-or-later
 * License URI:       https://www.gnu.org/licenses/gpl-2.0.html
 * Text Domain:       ${PLUGIN_SLUG}
 *
 * @package ${NAMESPACE}
 */

defined( 'ABSPATH' ) || exit;

add_action( 'init', static function () {
    foreach ( glob( __DIR__ . '/build/*', GLOB_ONLYDIR ) as \$block ) {
        register_block_type( \$block );
    }
} );
EOF

# ---------- package.json ----------
cat > "$OUTPUT/package.json" <<EOF
{
  "name": "${PLUGIN_SLUG}",
  "version": "0.1.0",
  "private": true,
  "scripts": {
    "start": "wp-scripts start",
    "build": "wp-scripts build",
    "format": "wp-scripts format",
    "lint:js": "wp-scripts lint-js",
    "lint:css": "wp-scripts lint-style",
    "plugin-zip": "wp-scripts plugin-zip",
    "packages-update": "wp-scripts packages-update"
  },
  "files": [
    "${PLUGIN_SLUG}.php",
    "build",
    "readme.txt",
    "LICENSE"
  ],
  "devDependencies": {
    "@wordpress/scripts": "^30.0.0"
  }
}
EOF

# ---------- .gitignore ----------
cat > "$OUTPUT/.gitignore" <<'EOF'
node_modules/
build/
vendor/
.DS_Store
*.zip
EOF

# ---------- block.json ----------
INTERACTIVITY_BLOCK=""
RENDER_LINE=""
VIEW_MODULE_LINE=""
EDITOR_SCRIPT_LINE='"editorScript": "file:./index.js",'
EDITOR_STYLE_LINE='"editorStyle": "file:./index.css",'
STYLE_LINE='"style": "file:./style-index.css"'

if [[ "$TYPE" == "dynamic" ]]; then
    RENDER_LINE='"render": "file:./render.php",'
fi

if [[ "$INTERACTIVITY" == "yes" ]]; then
    INTERACTIVITY_BLOCK='"interactivity": true,'
    VIEW_MODULE_LINE='"viewScriptModule": "file:./view.js",'
fi

cat > "$OUTPUT/src/$BLOCK_SLUG/block.json" <<EOF
{
  "\$schema": "https://schemas.wp.org/trunk/block.json",
  "apiVersion": 3,
  "name": "${PLUGIN_SLUG}/${BLOCK_SLUG}",
  "title": "${BLOCK_TITLE}",
  "category": "widgets",
  "icon": "smiley",
  "description": "${BLOCK_TITLE} block.",
  "keywords": ["${PLUGIN_SLUG}", "${BLOCK_SLUG}"],
  "version": "0.1.0",
  "textdomain": "${PLUGIN_SLUG}",
  "attributes": {
    "title": { "type": "string", "default": "" }
  },
  "supports": {
    ${INTERACTIVITY_BLOCK}
    "html": false,
    "anchor": true,
    "align": ["wide", "full"],
    "color": { "background": true, "text": true, "link": true },
    "spacing": { "margin": true, "padding": true, "blockGap": true },
    "typography": { "fontSize": true, "lineHeight": true }
  },
  "example": {
    "attributes": { "title": "Hello world" }
  },
  ${RENDER_LINE}
  ${VIEW_MODULE_LINE}
  ${EDITOR_SCRIPT_LINE}
  ${EDITOR_STYLE_LINE}
  ${STYLE_LINE}
}
EOF

# ---------- index.js ----------
if [[ "$TYPE" == "static" ]]; then
    cat > "$OUTPUT/src/$BLOCK_SLUG/index.js" <<EOF
import { registerBlockType } from '@wordpress/blocks';
import metadata from './block.json';
import Edit from './edit';
import save from './save';
import './style.scss';

registerBlockType( metadata.name, { edit: Edit, save } );
EOF
else
    cat > "$OUTPUT/src/$BLOCK_SLUG/index.js" <<EOF
import { registerBlockType } from '@wordpress/blocks';
import metadata from './block.json';
import Edit from './edit';
import './style.scss';

registerBlockType( metadata.name, { edit: Edit, save: () => null } );
EOF
fi

# ---------- edit.jsx ----------
cat > "$OUTPUT/src/$BLOCK_SLUG/edit.jsx" <<EOF
import { __ } from '@wordpress/i18n';
import { useBlockProps, RichText, InspectorControls } from '@wordpress/block-editor';
import { PanelBody } from '@wordpress/components';
import './editor.scss';

export default function Edit( { attributes, setAttributes } ) {
    const { title } = attributes;
    const blockProps = useBlockProps();

    return (
        <>
            <InspectorControls>
                <PanelBody title={ __( 'Settings', '${PLUGIN_SLUG}' ) }>
                    {/* Add controls here */}
                </PanelBody>
            </InspectorControls>

            <RichText
                tagName="h2"
                value={ title }
                onChange={ ( value ) => setAttributes( { title: value } ) }
                placeholder={ __( 'Enter heading…', '${PLUGIN_SLUG}' ) }
                { ...blockProps }
            />
        </>
    );
}
EOF

# ---------- save.jsx (static only) ----------
if [[ "$TYPE" == "static" ]]; then
    cat > "$OUTPUT/src/$BLOCK_SLUG/save.jsx" <<EOF
import { useBlockProps, RichText } from '@wordpress/block-editor';

export default function save( { attributes } ) {
    return (
        <RichText.Content
            tagName="h2"
            value={ attributes.title }
            { ...useBlockProps.save() }
        />
    );
}
EOF
fi

# ---------- render.php (dynamic only) ----------
if [[ "$TYPE" == "dynamic" ]]; then
    cat > "$OUTPUT/src/$BLOCK_SLUG/render.php" <<EOF
<?php
/**
 * Render template for ${PLUGIN_SLUG}/${BLOCK_SLUG}.
 *
 * @var array    \$attributes Resolved block attributes.
 * @var string   \$content    Inner blocks rendered HTML.
 * @var WP_Block \$block      Block instance, exposes \$block->context.
 */

\$title = isset( \$attributes['title'] ) ? (string) \$attributes['title'] : '';

\$wrapper_attributes = get_block_wrapper_attributes();
?>
<div <?php echo \$wrapper_attributes; ?>>
    <h2><?php echo esc_html( \$title ); ?></h2>
    <?php echo \$content; ?>
</div>
EOF
fi

# ---------- view.js (Interactivity API only) ----------
if [[ "$INTERACTIVITY" == "yes" ]]; then
    cat > "$OUTPUT/src/$BLOCK_SLUG/view.js" <<EOF
import { store, getContext } from '@wordpress/interactivity';

store( '${PLUGIN_SLUG}/${BLOCK_SLUG}', {
    state: {
        // shared reactive state
    },
    actions: {
        toggle() {
            const ctx = getContext();
            ctx.open = ! ctx.open;
        },
    },
    callbacks: {
        init() {
            // runs once when an element with data-wp-init mounts
        },
    },
} );
EOF
fi

# ---------- styles ----------
cat > "$OUTPUT/src/$BLOCK_SLUG/editor.scss" <<EOF
/* Editor-only styles for ${PLUGIN_SLUG}/${BLOCK_SLUG}. */
.wp-block-${PLUGIN_SLUG}-${BLOCK_SLUG} {
    /* editor styles */
}
EOF

cat > "$OUTPUT/src/$BLOCK_SLUG/style.scss" <<EOF
/* Editor + frontend styles for ${PLUGIN_SLUG}/${BLOCK_SLUG}. */
.wp-block-${PLUGIN_SLUG}-${BLOCK_SLUG} {
    /* shared styles */
}
EOF

echo
echo "Done. Project scaffolded at: $OUTPUT"
echo
echo "Next steps:"
echo "  cd $OUTPUT"
echo "  npm install"
echo "  npm run build"
echo "  # then activate the plugin in WordPress"
