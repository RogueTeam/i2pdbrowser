/*
 * Copyright (c) 2026, The PurpleI2P Project
 * This file is part of Purple i2pd project and licensed under BSD3
 * See full license text in LICENSE file at top of project tree
 */

const data = window.arguments[0];
const form = document.forms[0];

const { level } = form.elements;

level.value = data.level;
form.querySelector(":checked").focus();
form.addEventListener("change", () => {
  form.querySelector(".primary").disabled = level.value == data.level;
});

form.addEventListener("submit", event => {
  event.preventDefault();
  data.answer = level.value;
  window.close();
});

document.getElementById("cancel").addEventListener("click", () => window.close());
