import { afterEach, describe, expect, it, vi } from "vitest";
import { HttpClient } from "./http-client";
import { BadRequestError, HttpError, NotFoundError } from "./http-error";

const fetchMock = vi.fn<typeof fetch>();
vi.stubGlobal("fetch", fetchMock);

afterEach(() => fetchMock.mockReset());

function jsonResponse(status: number, body: unknown) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

const client = new HttpClient({ baseUrl: "http://api.test/", headers: { "X-App": "web" } });

describe("HttpClient", () => {
  it("joins the base URL and adds params, skipping undefined values", async () => {
    fetchMock.mockResolvedValue(jsonResponse(200, []));

    await client.get("/products", { params: { page: 2, search: undefined, active: true } });

    expect(fetchMock.mock.calls[0][0]).toBe("http://api.test/products?page=2&active=true");
  });

  it("sends the method, a JSON body and merged headers", async () => {
    fetchMock.mockResolvedValue(jsonResponse(201, { id: "1" }));

    const result = await client.post("/products", { name: "Apple" }, { headers: { "X-Request": "1" } });

    const init = fetchMock.mock.calls[0][1];
    expect(init?.method).toBe("POST");
    expect(init?.body).toBe(JSON.stringify({ name: "Apple" }));
    expect(init?.headers).toEqual({ "Content-Type": "application/json", "X-App": "web", "X-Request": "1" });
    expect(result).toEqual({ id: "1" });
  });

  it("returns undefined for an empty body and text for non-JSON responses", async () => {
    fetchMock.mockResolvedValueOnce(new Response(null, { status: 204 }));
    fetchMock.mockResolvedValueOnce(new Response("ok", { headers: { "Content-Type": "text/plain" } }));

    await expect(client.delete("/products/1")).resolves.toBeUndefined();
    await expect(client.get("/health")).resolves.toBe("ok");
  });

  it("throws the subclass for the status with the NestJS message", async () => {
    fetchMock.mockResolvedValue(jsonResponse(404, { statusCode: 404, message: "Product not found" }));

    const error = await client.get("/products/999").catch((e: unknown) => e);

    expect(error).toBeInstanceOf(NotFoundError);
    expect(error).toMatchObject({ status: 404, message: "Product not found" });
  });

  it("joins NestJS validation messages", async () => {
    fetchMock.mockResolvedValue(jsonResponse(400, { message: ["name should not be empty", "price must be a number"] }));

    const error = await client.post("/products", {}).catch((e: unknown) => e);

    expect(error).toBeInstanceOf(BadRequestError);
    expect(error).toMatchObject({ message: "name should not be empty, price must be a number" });
  });

  it("falls back to the status text when the body has no message", async () => {
    fetchMock.mockResolvedValue(new Response("", { status: 502, statusText: "Bad Gateway" }));

    const error = await client.get("/products").catch((e: unknown) => e);

    expect(error).toBeInstanceOf(HttpError);
    expect(error).toMatchObject({ status: 502, message: "Bad Gateway" });
  });
});
