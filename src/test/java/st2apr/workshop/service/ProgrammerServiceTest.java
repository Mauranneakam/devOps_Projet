package st2apr.workshop.service;

import org.junit.jupiter.api.Test;
import st2apr.workshop.model.Programmer;
import st2apr.workshop.repository.ProgrammerRepository;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;

class ProgrammerServiceTest {

    @Test
    void modifyProgrammerSavesUpdatedExpertiseLanguage() {
        // Préparer le programmeur existant et la modification demandée.
        ProgrammerRepository repository = mock(ProgrammerRepository.class);
        ProgrammerService service = new ProgrammerService(repository);

        Programmer existing = new Programmer();
        existing.setId(1L);
        existing.setFirstName("Ada");
        existing.setLastName("Lovelace");
        existing.setExpertiseLanguage("Java");

        Programmer update = new Programmer();
        update.setFirstName("Ada");
        update.setLastName("Lovelace");
        update.setExpertiseLanguage("Python");

        when(repository.findById(1L)).thenReturn(Optional.of(existing));
        when(repository.save(existing)).thenReturn(existing);

        // Exécuter la méthode à tester.
        Programmer result = service.modifyProgrammer(1L, update).orElseThrow();

        // Vérifier le résultat et l'appel au repository.
        assertEquals(1L, result.getId());
        assertEquals("Python", result.getExpertiseLanguage());
        verify(repository).save(argThat(programmer ->
                Long.valueOf(1L).equals(programmer.getId())
                        && "Python".equals(programmer.getExpertiseLanguage())));
    }

    @Test
    void modifyProgrammerDoesNotSaveWhenIdIsUnknown() {
        ProgrammerRepository repository = mock(ProgrammerRepository.class);
        ProgrammerService service = new ProgrammerService(repository);

        Long unknownId = 999L;
        Programmer update = new Programmer();
        update.setFirstName("Ada");
        update.setLastName("Lovelace");
        update.setExpertiseLanguage("Python");

        when(repository.findById(unknownId)).thenReturn(Optional.empty());

        Optional<Programmer> result = service.modifyProgrammer(unknownId, update);

        assertTrue(result.isEmpty());
        verify(repository, never()).save(any(Programmer.class));
    }
}