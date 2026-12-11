import { Component, OnInit, inject, signal } from '@angular/core';
import { HelloService } from './hello.service';

@Component({
  selector: 'app-root',
  styleUrl: './app.css',
  templateUrl: './app.html',
})
export class App implements OnInit {
  private readonly helloService = inject(HelloService);

  protected readonly message = signal('');
  protected readonly errorMessage = signal('');
  protected readonly isLoading = signal(true);

  ngOnInit(): void {
    this.loadMessage();
  }

  protected loadMessage(): void {
    this.isLoading.set(true);
    this.errorMessage.set('');

    this.helloService.getMessage().subscribe({
      next: ({ message }) => {
        this.message.set(message);
        this.isLoading.set(false);
      },
      error: () => {
        this.message.set('');
        this.errorMessage.set('Não foi possível carregar a resposta. Tente novamente.');
        this.isLoading.set(false);
      },
    });
  }
}
