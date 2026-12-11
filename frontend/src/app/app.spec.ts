import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { App } from './app';

describe('App', () => {
  let httpTestingController: HttpTestingController;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [App],
      providers: [provideHttpClient(), provideHttpClientTesting()],
    }).compileComponents();
    httpTestingController = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpTestingController.verify();
  });

  it('loads and displays the backend response from the relative API URL', () => {
    const fixture = TestBed.createComponent(App);
    fixture.detectChanges();

    const request = httpTestingController.expectOne('/api/hello');
    expect(request.request.method).toBe('GET');
    request.flush({ message: 'Backend conectado.' });
    fixture.detectChanges();

    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.querySelector('[role="status"]')?.textContent).toContain('Backend conectado.');
  });

  it('shows an error and allows the request to be retried', () => {
    const fixture = TestBed.createComponent(App);
    fixture.detectChanges();
    httpTestingController.expectOne('/api/hello').flush(null, { status: 503, statusText: 'Unavailable' });
    fixture.detectChanges();

    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.querySelector('[role="alert"]')?.textContent).toContain('Tente novamente.');

    compiled.querySelector('button')?.click();
    fixture.detectChanges();
    const retry = httpTestingController.expectOne('/api/hello');
    retry.flush({ message: 'Backend conectado.' });
    fixture.detectChanges();

    expect(compiled.querySelector('[role="status"]')?.textContent).toContain('Backend conectado.');
  });
});
