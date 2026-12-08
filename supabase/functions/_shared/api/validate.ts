/**
 * Input checks for callables. Clients are untrusted, so every field is checked
 * and a clear 'invalid-argument' error goes back to the app.
 */
import { ApiError } from '../errors.ts';
import { IsoDate, isHHmm, isIsoDate } from '../domain/time.ts';

function bad(message: string): never {
  throw new ApiError('invalid-argument', message);
}

export function asObject(data: unknown): Record<string, unknown> {
  if (!data || typeof data !== 'object' || Array.isArray(data)) bad('Request body must be an object.');
  return data as Record<string, unknown>;
}

export function str(data: Record<string, unknown>, key: string, opts: { max?: number; optional?: boolean } = {}): string {
  const value = data[key];
  if ((value === undefined || value === null || value === '') && opts.optional) return '';
  if (typeof value !== 'string' || value.trim() === '') bad(`${key} is required.`);
  const trimmed = value.trim();
  if (opts.max && trimmed.length > opts.max) bad(`${key} is too long (max ${opts.max}).`);
  return trimmed;
}

/** Integers only: money is paise and quantities are whole units. */
export function int(data: Record<string, unknown>, key: string, min: number, max: number): number {
  const value = data[key];
  if (typeof value !== 'number' || !Number.isInteger(value)) bad(`${key} must be a whole number.`);
  if (value < min || value > max) bad(`${key} must be between ${min} and ${max}.`);
  return value;
}

export function optionalNumber(data: Record<string, unknown>, key: string): number | null {
  const value = data[key];
  if (value === undefined || value === null) return null;
  if (typeof value !== 'number' || !Number.isFinite(value)) bad(`${key} must be a number.`);
  return value;
}

export function bool(data: Record<string, unknown>, key: string, fallback?: boolean): boolean {
  const value = data[key];
  if (value === undefined && fallback !== undefined) return fallback;
  if (typeof value !== 'boolean') bad(`${key} must be true or false.`);
  return value;
}

export function date(data: Record<string, unknown>, key: string): IsoDate {
  const value = data[key];
  if (!isIsoDate(value)) bad(`${key} must be a date like 2026-12-09.`);
  return value;
}

export function time(data: Record<string, unknown>, key: string): string {
  const value = data[key];
  if (!isHHmm(value)) bad(`${key} must be a time like 20:00.`);
  return value;
}

export function oneOf<T extends string>(data: Record<string, unknown>, key: string, allowed: readonly T[]): T {
  const value = data[key];
  if (typeof value !== 'string' || !allowed.includes(value as T)) bad(`${key} must be one of: ${allowed.join(', ')}.`);
  return value as T;
}

/** Ids we put into row keys or Cloudinary public ids. */
export function id(data: Record<string, unknown>, key: string): string {
  const value = data[key];
  if (typeof value !== 'string' || !/^[A-Za-z0-9_-]{1,128}$/.test(value)) bad(`${key} is not a valid id.`);
  return value;
}
