#!/usr/bin/env bash

# MIT License
# Static site builder shell script

# Script exits on error, treat unset variables as error, pipefail
set -euo pipefail

# Global Variables
CONTENT_DIR="content"
POSTS_DIR="$CONTENT_DIR/posts"
INCLUDE_DIR="include"
PUBLIC_DIR="public"
IMG_DIR="$INCLUDE_DIR/img"

HEADER="$INCLUDE_DIR/header.html"
FOOTER="$INCLUDE_DIR/footer.html"

# Function Definitions
# Copies static assets such as images and stylesheet.
copyAssets() {
	echo "Copying static assets..."
	rm -rf "$PUBLIC_DIR/img"

	# copy images
	if [ -d "$IMG_DIR" ]; then
		cp -r "$IMG_DIR" "$PUBLIC_DIR/"
	fi

	# copy stylesheet
	if [ -f "$INCLUDE_DIR/style.css" ]; then
		cp "$INCLUDE_DIR/style.css" "$PUBLIC_DIR/"
	fi
}

# Builds the posts.
buildPosts()
{
	local file

	echo "Building posts..."
	HOMEPAGE_LIST=$(mktemp)

	for file in "$POSTS_DIR"/*.md; do
		[ -e "$file" ] || continue # need this condition in case no .md's exist

		# Parse metadata from top comment block from post.
		# -n only prints lines matching pattern, sed's default is to print all
		# s/.../.../ substitute and replace command
		# ^ -> start of line
		# title: -> literal text title
		# [[:space:]]* -> any amount of whitespace characters
		# // -> replace with nothing
		# p -> print only if substitution succeeded
		local title=$(sed -n 's/^title:[[:space:]]*//p' "$file")
		local dateVal=$(sed -n 's/^date:[[:space:]]*//p' "$file")

		local base=$(basename "$file" .md) # Basename is file name without directory paths and file extension
		local outfile="$PUBLIC_DIR/posts/$base.html" # filename of post being assembled

		echo " -> $file -> $outfile"

		# Convert markdown to HTML
		local post_body=$(cmark "$file")

		# Glue it together
		{
			cat "$HEADER"
			echo "$post_body"
			cat "$FOOTER"
		} > "$outfile"

		echo "<li><span class='post-date'>$dateVal</span> - <a href='posts/$base.html'>$title</a></li>" >> "$HOMEPAGE_LIST" # Append to homepage list
	done
}

# Constructs the homepage
buildIndex()
{
	echo "Building homepage..."

	local homepage_content=$(sort -r "$HOMEPAGE_LIST") # Sort posts by date descending

	# Optional: include index.html in content/ to get a block on homepage for welcome text.
	local intro_html=""
	if [ -f "$CONTENT_DIR/index.md" ]; then
		intro_html=$(cmark "$CONTENT_DIR/index.md")
	fi

	# Generate index.html
	cat "$HEADER" > "$PUBLIC_DIR/index.html"
	echo "$intro_html</main><main>" >> "$PUBLIC_DIR/index.html" # jank
	echo "<h1>Bulletin</h1><ul>$homepage_content</ul>" >> "$PUBLIC_DIR/index.html"
	cat "$FOOTER" >> "$PUBLIC_DIR/index.html"
}

# Constructs the other pages besides posts and homepage
buildChildren()
{
	local file

	echo "Building other pages..."

	for file in "$CONTENT_DIR"/*.md; do
		[ -e "$file" ] || continue
		local base=$(basename "$file" .md)
		
		[ "$base" == "posts" ] && continue # Skip posts
		[ "$base" == "index" ] && continue # Skip index.md

		local outfile="$PUBLIC_DIR/$base.html"
		local page_body=$(cmark "$file")
		{
			cat "$HEADER"
			echo "$page_body"
			cat "$FOOTER"
		} > "$outfile"
	done
}

# Cleans temporary files
cleanUp()
{
	rm $HOMEPAGE_LIST
}

# main
main()
{
	# cleans up regardless of success
	trap cleanUp EXIT

	rm -rf $PUBLIC_DIR
	mkdir -p "$PUBLIC_DIR/posts"

	copyAssets
	buildPosts
	buildIndex
	buildChildren

	echo "Done! All pages are in $PUBLIC_DIR/"
}

main "$@"
