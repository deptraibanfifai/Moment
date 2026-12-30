import { parsePort } from './app.config';

describe('PORT', () => {
  it('defaults to 3000 and accepts a configured port', () => {
    expect(parsePort()).toBe(3000);
    expect(parsePort('3101')).toBe(3101);
  });

  it.each(['', '0', '65536', '3.5', '3e3', 'abc'])('rejects "%s"', (input) => {
    expect(() => parsePort(input)).toThrow('PORT');
  });
});
