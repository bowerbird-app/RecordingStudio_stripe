import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    url: String,
    delay: { type: Number, default: 250 }
  }

  static targets = ["frame"]

  connect() {
    this.form = this.element.closest("form")
    this.refreshPreview = this.refreshPreview.bind(this)
    this.scheduleRefresh = this.scheduleRefresh.bind(this)
    this.form?.addEventListener("input", this.scheduleRefresh)
    this.form?.addEventListener("change", this.scheduleRefresh)
    this.form?.addEventListener("list:reordered", this.scheduleRefresh)
  }

  disconnect() {
    this.form?.removeEventListener("input", this.scheduleRefresh)
    this.form?.removeEventListener("change", this.scheduleRefresh)
    this.form?.removeEventListener("list:reordered", this.scheduleRefresh)
    clearTimeout(this.timer)
    this.abortController?.abort()
  }

  scheduleRefresh() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.refreshPreview(), this.delayValue)
  }

  async refreshPreview() {
    if (!this.form || !this.urlValue) return

    this.abortController?.abort()
    this.abortController = new AbortController()

    const body = new FormData(this.form)
    body.delete("_method")
    body.delete("authenticity_token")

    const headers = {
      Accept: "text/html",
      "Turbo-Frame": "plan-card-preview"
    }
    const token = document.querySelector("meta[name='csrf-token']")?.content
    if (token) headers["X-CSRF-Token"] = token

    try {
      const response = await fetch(this.urlValue, {
        method: "POST",
        body,
        headers,
        signal: this.abortController.signal,
        credentials: "same-origin"
      })
      if (!response.ok) return

      const html = await response.text()
      const nextFrame = new DOMParser()
        .parseFromString(html, "text/html")
        .querySelector("turbo-frame#plan-card-preview")
      const currentFrame = this.hasFrameTarget
        ? this.frameTarget
        : this.element.querySelector("turbo-frame#plan-card-preview")
      if (nextFrame && currentFrame) currentFrame.replaceWith(nextFrame)
    } catch (error) {
      if (error.name !== "AbortError") throw error
    }
  }
}
