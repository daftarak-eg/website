# daftarak-eg.com

The site at https://daftarak-eg.com is built automatically from
[daftarak-eg.github.io](https://github.com/daftarak-eg/daftarak-eg.github.io), every 6 hours
and on every push here. Nothing is edited by hand in this repo.

- Tutorial videos (`*.mp4` from minaisaac129-lgtm/daftarak) are added to `daftarak/`.
- `app/` and `daftarak/` are copied unchanged, so the app's signature and signed updates stay valid.
- Only `index.html`, `terms.html` and `store/index.html` get the new address, and the desktop download (`Daftarak.html`, the latest GitHub release file) is served from the domain.
- The original github.io site is never changed or redirected: shops already using it keep their data there.

To publish now: Actions → Deploy daftarak-eg.com → Run workflow.
