browser.tabs.onCreated.addListener(async (tab) => {
  const win = await browser.windows.get(tab.windowId, {
    populate: true,
  });
  if (win.tabs.length <= 1) return;

  await browser.windows.create({ tabId: tab.id });
});

// Toolbar button, stands in for the hidden hamburger menu entry.
browser.browserAction.onClicked.addListener(() =>
  browser.windows.create({ incognito: true })
);

// Firefox refuses to create a private window unless the extension
// may run in private windows. Toggling that in about:addons reloads
// the extension, so checking each time this page loads is enough.
async function guardPrivateWindowButton() {
  if (await browser.extension.isAllowedIncognitoAccess()) return;

  await browser.browserAction.disable();
  await browser.browserAction.setTitle({
    title:
      "New private window: allow Tabs to Windows to " +
      "run in private windows in about:addons",
  });
}

guardPrivateWindowButton();
