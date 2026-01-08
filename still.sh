#!/usr/bin/env bash

# MIT License
# Static site builder shell script

# Script exits on error, treat unset variables as error, pipefail
set -euo pipefail

# Macros
CONTENT_DIR="content"
POSTS_DIR="$CONTENT_DIR/posts"
INCLUDE_DIR="include"
PUBLIC_DIR="public"


HEADER="$INCLUDE_DIR/header.html"
FOOTER="$INCLUDE_DIR/footer.html"
IMG_DIR="$INCLUDE_DIR/img"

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
buildPosts() {
	echo "Building posts..."

	HOMEPAGE_LIST=$(mktemp)

	for FILE in "$POSTS_DIR"/*.md; do
		[ -e "$FILE" ] || continue # need this condition in case no .md's exist

		# Parse metadata from top comment block from post.
		# -n only prints lines matching pattern, sed's default is to print all
		# s/.../.../ substitute and replace command
		# ^ -> start of line
		# title: -> literal text title
		# [[:space:]]* -> any amount of whitespace characters
		# // -> replace with nothing
		# p -> print only if substitution succeeded
		TITLE=$(sed -n 's/^title:[[:space:]]*//p' "$FILE")
		DATE=$(sed -n 's/^date:[[:space:]]*//p' "$FILE")

		BASENAME=$(basename "$FILE" .md) # Basename is file name without directory paths and file extension
		OUTFILE="$PUBLIC_DIR/posts/$BASENAME.html" # filename of post being assembled

		echo " -> $FILE -> $OUTFILE"

		# Convert markdown to HTML
		POST_BODY=$(cmark "$FILE")

		# Glue it together
		{
			cat "$HEADER"
			echo "$POST_BODY"
			cat "$FOOTER"
		} > "$OUTFILE"

		echo "<li><span class='post-date'>$DATE</span> - <a href='posts/$BASENAME.html'>$TITLE</a></li>" >> "$HOMEPAGE_LIST" # Append to homepage list
	done
}

# Constructs the homepage
buildIndex() {
	echo "Building homepage..."

	HOMEPAGE_CONTENT=$(sort -r "$HOMEPAGE_LIST") # Sort posts by date descending

	# Optional: include index.html in content/ to get a block on homepage for welcome text.
	INTRO_HTML=""
	if [ -f "$CONTENT_DIR/index.md" ]; then
		INTRO_HTML=$(cmark "$CONTENT_DIR/index.md")
	fi

	# Generate index.html
	cat "$HEADER" > "$PUBLIC_DIR/index.html"
	echo "$INTRO_HTML</main><main>" >> "$PUBLIC_DIR/index.html" # jank
	echo "<h1>Blog</h1><ul>$HOMEPAGE_CONTENT</ul>" >> "$PUBLIC_DIR/index.html"
	cat "$FOOTER" >> "$PUBLIC_DIR/index.html"
}

# Constructs the other pages besides posts and homepage
buildChildren() {
	echo "Building other pages..."

	for FILE in "$CONTENT_DIR"/*.md; do
		[ -e "$FILE" ] || continue
		BASENAME=$(basename "$FILE" .md)
		
		[ "$BASENAME" == "posts" ] && continue # Skip posts
		[ "$BASENAME" == "index" ] && continue # Skip index.md

		OUTFILE="$PUBLIC_DIR/$BASENAME.html"
		PAGE_BODY=$(cmark "$FILE")
		{
			cat "$HEADER"
			echo "$PAGE_BODY"
			cat "$FOOTER"
		} > "$OUTFILE"
	done
}

# Cleans temporary files
cleanUp() {
	rm $HOMEPAGE_LIST
}

main() {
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
