/*
 * Copyright (c) 2026, The PurpleI2P Project
 * This file is part of Purple i2pd project and licensed under BSD3
 * See full license text in LICENSE file at top of project tree
 */

const data = window.arguments[0];
const form = document.forms[0];
const element = id => document.getElementById(id);

function show() {
  element("problem").textContent = data.problem;
  element("problem").hidden = !data.problem;
  element("stored-title").textContent = data.isStored ? "Use the stored router" : "Keep the router";
  element("stored-speed").textContent = data.isStored ? "Connects faster" : "Connects faster next time";
  element("stored-place").textContent = data.folder
    ? `It is stored in ${data.folder}`
    : "Not possible here, because the folder of the browser cannot be changed.";
  form.querySelector("[value=stored]").disabled = !data.folder;
  element("delete").hidden = !data.isStored;
}

form.addEventListener("submit", event => {
  event.preventDefault();
  data.answer = form.elements.router.value;
  window.close();
});

element("delete").addEventListener("click", async () => {
  await IOUtils.remove(data.folder, { recursive: true });
  data.isStored = false;
  form.elements.router.value = "fresh";
  show();
});

show();
