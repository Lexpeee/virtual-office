// All selectors start with .po- so the host page's styles are left alone.
// The host gives the container a definite height; .po-office fills it.
export const css = `
.po-office {
  position: relative;
  isolation: isolate;
  container: po-office / inline-size;
  display: flex;
  flex-wrap: wrap;
  width: 100%;
  height: 100%;
  overflow: hidden;
  box-sizing: border-box;
  background: #1a1420;
  color: #f4efe6;
  font: 14px/1.4 ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
  text-align: left;
}
.po-office *,
.po-office *::before,
.po-office *::after {
  box-sizing: border-box;
}
.po-office:focus {
  outline: 2px solid #f2b63d;
  outline-offset: -2px;
}
/* Drawn over the children: an inset outline can hide under the canvas. */
.po-office:focus::after {
  content: '';
  position: absolute;
  inset: 0;
  border: 2px solid #f2b63d;
  pointer-events: none;
  z-index: 2;
}
.po-stage {
  position: relative;
  flex: 1 1 0;
  min-width: 0;
  height: 100%;
  overflow: hidden;
  background: #322c4a;
}
.po-canvas {
  position: absolute;
  inset: 0;
  display: block;
  width: 100%;
  height: 100%;
  image-rendering: pixelated;
}
.po-overlay {
  position: absolute;
  inset: 0;
  overflow: hidden;
  pointer-events: none;
}
.po-zoom {
  position: absolute;
  right: 12px;
  bottom: 12px;
  display: flex;
  gap: 6px;
}
.po-zoom-button {
  width: 36px;
  height: 36px;
  padding: 0;
  border: 2px solid #4a4266;
  border-radius: 4px;
  background: #241e30;
  color: #f4efe6;
  font: inherit;
  font-size: 20px;
  line-height: 1;
  cursor: pointer;
}
.po-zoom-button:focus-visible {
  outline: 2px solid #f2b63d;
  outline-offset: 1px;
}
.po-zoom-button:disabled {
  opacity: 0.4;
  cursor: default;
}
.po-panel {
  display: flex;
  flex-direction: column;
  flex: 0 0 260px;
  min-width: 0;
  height: 100%;
  gap: 8px;
  padding: 10px;
  background: #241e30;
  border-left: 2px solid #4a4266;
}
.po-log {
  flex: 1 1 0;
  min-height: 48px;
  overflow-y: auto;
  overflow-wrap: anywhere;
}
.po-message {
  margin: 0 0 6px;
  white-space: pre-wrap;
}
.po-message-name {
  margin-right: 6px;
  color: #f2b63d;
  font-weight: 700;
}
.po-message-name::after {
  content: ':';
}
.po-field {
  display: flex;
  flex-direction: column;
  gap: 4px;
  margin: 0;
}
.po-label {
  font-weight: 700;
}
.po-input {
  width: 100%;
  margin: 0;
  padding: 6px 8px;
  border: 2px solid #4a4266;
  border-radius: 4px;
  background: #1a1420;
  color: #f4efe6;
  font: inherit;
}
.po-input::placeholder {
  color: #a59dbc;
}
.po-input:focus {
  border-color: #f2b63d;
  outline: 2px solid #f2b63d;
  outline-offset: 1px;
}
.po-hint {
  color: #a59dbc;
  font-size: 11px;
}
.po-tag,
.po-bubble {
  position: absolute;
  top: 0;
  left: 0;
  width: max-content;
}
.po-tag {
  padding: 1px 6px;
  border-radius: 3px;
  background: #1a1420;
  color: #fff;
  font-size: 12px;
  font-weight: 700;
  line-height: 16px;
  letter-spacing: 0.06em;
  text-transform: uppercase;
  white-space: nowrap;
}
.po-tag[data-status]::before {
  content: '';
  display: inline-block;
  width: 8px;
  height: 8px;
  margin-right: 5px;
  border-radius: 50%;
  background: #62c370;
}
.po-tag[data-status='busy']::before {
  background: #e5484d;
}
.po-tag[data-status='away']::before {
  background: #f2cf4a;
}
.po-plate {
  background: #f3ebd8;
  color: #1a1420;
  font-size: 10px;
  line-height: 13px;
}
.po-team {
  flex: 0 1 auto;
  min-height: 24px;
  overflow-y: auto;
  margin: 0;
  padding: 0 0 8px;
  border-bottom: 2px solid #4a4266;
  list-style: none;
}
.po-status {
  width: 100%;
  padding: 4px 6px;
  border: 2px solid #4a4266;
  border-radius: 4px;
  background: #1a1420;
  color: #f4efe6;
  font: inherit;
}
.po-bubble {
  max-width: min(200px, 100%);
  display: -webkit-box;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 3;
  overflow: hidden;
  padding: 0 8px;
  border: 2px solid #1a1420;
  border-radius: 6px;
  background: #fffaf0;
  color: #1a1420;
  font-size: 12px;
  line-height: 16px;
  overflow-wrap: anywhere;
  z-index: 1;
}
@container po-office (max-width: 599px) {
  .po-stage {
    flex-basis: 100%;
    height: calc(100% - max(45%, min(285px, 65%)));
  }
  .po-panel {
    flex-basis: 100%;
    height: max(45%, min(285px, 65%));
    border-left: 0;
    border-top: 2px solid #4a4266;
  }
  .po-panel > .po-field:first-child {
    flex-direction: row;
    align-items: center;
    gap: 8px;
  }
  .po-label {
    white-space: nowrap;
  }
  .po-team {
    display: flex;
    flex-wrap: wrap;
    gap: 0 12px;
  }
}
`;
