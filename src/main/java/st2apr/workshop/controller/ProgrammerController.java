package st2apr.workshop.controller;


import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import st2apr.workshop.model.Programmer;
import st2apr.workshop.repository.ProgrammerRepository;
import st2apr.workshop.service.ProgrammerService;

import java.util.List;
import java.util.Optional;

@RestController
public class ProgrammerController {
    private final ProgrammerService programmerService;

    public ProgrammerController(ProgrammerService programmerService) {
        this.programmerService = programmerService;
    }
    @GetMapping ("/programmers")
    public List<Programmer> getProgrammers() {
        return programmerService.getAllProgrammers();

        //return List.of("Hello", "ST2APR", "2026-27");
    }
    @GetMapping ("/programmers/{id}")
    public Optional<Programmer> getOneProgrammers(@PathVariable Long id){
        return programmerService.getOneProgrammers(id);

    }
    @DeleteMapping("/programmers/del/{id}")
    public void delOneProgrammers(@PathVariable Long id){
        programmerService.delOneProgrammers(id);
        
    }
    @PutMapping("/{id}")
    public Optional<Programmer> modifyProgrammer(@PathVariable Long id){
        return programmerService.modifyProgrammer(id);
    }


}
