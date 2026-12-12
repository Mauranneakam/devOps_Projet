package st2apr.workshop.service;

import jakarta.transaction.Transactional;
import org.hibernate.sql.Delete;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import st2apr.workshop.model.Programmer;
import st2apr.workshop.repository.ProgrammerRepository;

import java.util.List;
import java.util.Optional;

@Service
public class ProgrammerService {
    @Autowired
    private final ProgrammerRepository programmerRepository;

    public ProgrammerService(ProgrammerRepository programmerRepository) {
        this.programmerRepository = programmerRepository;
    }
    public List<Programmer> getAllProgrammers() {

        return programmerRepository.findAll();
    }
    public Optional<Programmer> getOneProgrammers(Long id) {

        return programmerRepository.findById(id);
    }
    @Transactional
    public void delOneProgrammers(Long id) {
        programmerRepository.deleteById(id);

    }
    public Optional<Programmer> modifyProgrammer(Long id, Programmer update) {
        return programmerRepository.findById(id).map(programmer -> {
            programmer.setFirstName(update.getFirstName());
            programmer.setLastName(update.getLastName());
            programmer.setAddress(update.getAddress());
            programmer.setExpertiseLanguage(update.getExpertiseLanguage());
            programmer.setFavoriteBook(update.getFavoriteBook());
            programmer.setSalary(update.getSalary());
            return programmerRepository.save(programmer);
        });
    }

    public Programmer createProgrammer(Programmer programmer) {
        programmer.setId(null);
        return programmerRepository.save(programmer);
    }
}
