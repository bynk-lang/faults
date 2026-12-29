// Copies the text a button names. The buttons are hidden until this runs.
for (const button of document.querySelectorAll("button[data-copy]")) {
	const label = button.textContent;
	button.hidden = false;
	button.addEventListener("click", async () => {
		try {
			await navigator.clipboard.writeText(document.getElementById(button.dataset.copy).textContent);
			button.textContent = "Copied";
		} catch {
			button.textContent = "Not copied: select the text instead";
		}
		setTimeout(() => { button.textContent = label; }, 2000);
	});
}
