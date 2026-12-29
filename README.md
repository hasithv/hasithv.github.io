# HasithAlted

## Local preview

Run in Terminal:

```sh
cd /Users/hvattikuti/Documents/blog
bash scripts/serve.sh
```

Open http://localhost:1313/. Saving changes automatically reloads the preview.
Press **Control+C** in that terminal to stop the server. If port 1313 is already
in use, stop the existing server or run `bash scripts/serve.sh --port 1314`.

The script uses Hugo on your PATH, falling back to the existing temporary
installation at `/tmp/blog-hugo/hugo`. For a permanent installation on this Mac,
run `brew install hugo`. The preview renders in memory so it does not overwrite
the tracked production files in `public/`.

## Editing

- Introduction: `hugo.yaml`, under `params.homeInfoParams`.
- Posts: `content/posts/`; most posts use an `index.md` file.
- Broadband detector post: `content/posts/gw-detector-broadband/index.md`.
- Site styling: `assets/css/extended/book.css`.
- Footer artwork: `layouts/partials/forest_footer.html` and `assets/images/`.

Current artwork sources are kept in `assets/images/`; old design experiments
have been removed. Hugo's regenerated image cache is ignored by Git.
