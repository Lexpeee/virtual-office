# pixel-office

A walkable pixel-art office with chat and name tags, for one player.

## Try it

From the project root:

```bash
npm install
npm run dev
```

## Use it in another Next.js app

1. In this folder, make the package file: `npm pack -w sdk`
2. In the other app, install it: `npm install /path/to/pixel-office-0.1.0.tgz`
3. Copy the pictures into the app's public folder:

```bash
cp -R node_modules/pixel-office/assets/. public/office
```

4. Mount it from a client component (see `demo/src/app/office.tsx`):

```js
const office = createOffice(element, {
  user: { name: "John" },
  onMessage: (text) => {},
});
// later
office.destroy();
```

Desks and status:

```js
createOffice(element, {
  coworkers: [{ id: "builder", name: "Builder", desk: 0, status: "busy" }],
  onDeskChange: (desk) => {},   // save it; pass back as user.desk
  onStatusChange: (status) => {},
});
office.setStatus("builder", "available");
```

Give the element a height. Keys only work while the office has focus.

Options and methods are typed in `index.d.ts`. The package is not published yet.

## After changing the art

Running `models/office/draw.lua` does not update the package. Copy `ground.png`, `objects.png` and `map.json` from `models/office/` to `sdk/assets/office/`.

## Live coworkers

`office.setCoworkers([{ id, name, status }])` replaces who is in the office while it runs.
Leave `desk` out to take a free one. For showing Claude Code helpers this way, see
[docs/helper-tracking.md](../docs/helper-tracking.md).
